import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class SettingsSyncResult {
  const SettingsSyncResult({
    required this.uploadedCount,
    required this.conflictCount,
  });

  final int uploadedCount;
  final int conflictCount;
}

class _VersionConflict implements Exception {
  const _VersionConflict();
}

class SettingsSyncService {
  SettingsSyncService({
    required Database database,
    FirebaseFirestore? firestore,
    this.storeId = 'default',
  }) : _database = database,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final Database _database;
  final FirebaseFirestore _firestore;
  final String storeId;

  DocumentReference<Map<String, dynamic>> get _store =>
      _firestore.collection('stores').doc(storeId);

  Future<SettingsSyncResult> sync() async {
    final uploadedCount = await _uploadPendingChanges();
    await _pullRemoteSettings();

    final conflicts = await _database.query(
      'pending_changes',
      columns: ['id'],
      where: 'status = ? AND entity_type IN (?, ?)',
      whereArgs: ['conflict', 'location', 'product'],
    );

    return SettingsSyncResult(
      uploadedCount: uploadedCount,
      conflictCount: conflicts.length,
    );
  }

  Future<int> _uploadPendingChanges() async {
    final changes = await _database.query(
      'pending_changes',
      where: 'status = ? AND entity_type IN (?, ?)',
      whereArgs: ['pending', 'location', 'product'],
      orderBy: 'queued_at_utc_ms',
    );

    var uploadedCount = 0;

    for (final change in changes) {
      final entityType = change['entity_type'] as String;
      final entityId = change['entity_id'] as String;
      final changeId = change['id'] as String;
      final payloadJson = change['payload_json'] as String;
      final baseVersion = change['base_version'] as int? ?? 0;

      final decodedPayload = jsonDecode(payloadJson);
      if (decodedPayload is! Map) {
        throw const FormatException('Queued settings payload is not an object.');
      }
      final payload = Map<String, dynamic>.from(decodedPayload);

      final collection = switch (entityType) {
        'location' => _store.collection('locations'),
        'product' => _store.collection('products'),
        _ => throw FormatException('Unsupported settings entity: $entityType'),
      };
      final document = collection.doc(entityId);

      try {
        final newVersion = await _firestore.runTransaction<int>(
          (transaction) async {
            final remote = await transaction.get(document);
            final currentVersion = _readVersion(remote.data());

            if (currentVersion != baseVersion) {
              throw const _VersionConflict();
            }

            final nextVersion = currentVersion + 1;
            transaction.set(
              document,
              {
                ...payload,
                'version': nextVersion,
                'updatedAt': FieldValue.serverTimestamp(),
              },
              SetOptions(merge: true),
            );

            return nextVersion;
          },
        );

        await _markUploaded(
          entityType: entityType,
          entityId: entityId,
          changeId: changeId,
          payloadJson: payloadJson,
          serverVersion: newVersion,
        );
        uploadedCount++;
      } on _VersionConflict {
        await _markConflict(changeId, payloadJson);
      }
    }

    return uploadedCount;
  }

  Future<void> _markUploaded({
    required String entityType,
    required String entityId,
    required String changeId,
    required String payloadJson,
    required int serverVersion,
  }) async {
    final table = switch (entityType) {
      'location' => 'locations',
      'product' => 'products',
      _ => throw FormatException('Unsupported settings entity: $entityType'),
    };

    await _database.transaction((transaction) async {
      await transaction.update(
        table,
        {'server_version': serverVersion},
        where: 'id = ?',
        whereArgs: [entityId],
      );

      final latest = await transaction.query(
        'pending_changes',
        where: 'id = ?',
        whereArgs: [changeId],
        limit: 1,
      );

      if (latest.isEmpty) return;

      if (latest.single['payload_json'] == payloadJson) {
        await transaction.delete(
          'pending_changes',
          where: 'id = ?',
          whereArgs: [changeId],
        );
      } else {
        // The local value changed while the upload was in progress.
        await transaction.update(
          'pending_changes',
          {'base_version': serverVersion},
          where: 'id = ?',
          whereArgs: [changeId],
        );
      }
    });
  }

  Future<void> _markConflict(String changeId, String payloadJson) async {
    await _database.update(
      'pending_changes',
      {'status': 'conflict'},
      where: 'id = ? AND payload_json = ?',
      whereArgs: [changeId, payloadJson],
    );
  }

  Future<void> _pullRemoteSettings() async {
    final remoteLocations = await _store.collection('locations').get();

    for (final document in remoteLocations.docs) {
      final data = document.data();
      final name = _requiredString(data, 'name');
      final address = _requiredString(data, 'address');
      final version = _readVersion(data);

      await _database.transaction((transaction) async {
        if (await _hasQueuedChange(transaction, 'location', document.id)) {
          return;
        }

        final local = await transaction.query(
          'locations',
          where: 'id = ?',
          whereArgs: [document.id],
          limit: 1,
        );

        final values = {
          'name': name,
          'address': address,
          'server_version': version,
        };

        if (local.isEmpty) {
          await transaction.insert('locations', {
            'id': document.id,
            ...values,
          });
        } else {
          await transaction.update(
            'locations',
            values,
            where: 'id = ?',
            whereArgs: [document.id],
          );
        }
      });
    }

    final remoteProducts = await _store.collection('products').get();

    for (final document in remoteProducts.docs) {
      final data = document.data();
      if (!data.containsKey('lowStockThreshold')) continue;

      final threshold = data['lowStockThreshold'];
      if (threshold is! int || threshold < 0) {
        throw FormatException(
          'Invalid lowStockThreshold for product ${document.id}.',
        );
      }

      final version = _readVersion(data);

      await _database.transaction((transaction) async {
        if (await _hasQueuedChange(transaction, 'product', document.id)) {
          return;
        }

        final local = await transaction.query(
          'products',
          where: 'id = ?',
          whereArgs: [document.id],
          limit: 1,
        );

        // Product catalog syncing is separate; only update products already
        // present in the local catalog.
        if (local.isEmpty) return;

        await transaction.update(
          'products',
          {
            'low_stock_threshold': threshold,
            'server_version': version,
          },
          where: 'id = ?',
          whereArgs: [document.id],
        );
      });
    }
  }

  Future<bool> _hasQueuedChange(
    DatabaseExecutor executor,
    String entityType,
    String entityId,
  ) async {
    final rows = await executor.query(
      'pending_changes',
      columns: ['id'],
      where: 'entity_type = ? AND entity_id = ?',
      whereArgs: [entityType, entityId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  String _requiredString(Map<String, dynamic> data, String field) {
    final value = data[field];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Missing or invalid "$field" in Firestore data.');
    }
    return value.trim();
  }

  int _readVersion(Map<String, dynamic>? data) {
    final value = data?['version'];
    if (value == null) return 0;
    if (value is! num || value < 0 || value != value.toInt()) {
      throw const FormatException('Invalid Firestore document version.');
    }
    return value.toInt();
  }
}