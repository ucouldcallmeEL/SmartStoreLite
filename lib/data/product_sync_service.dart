import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class ProductSyncSummary {
  const ProductSyncSummary({
    this.uploaded = 0,
    this.downloaded = 0,
    this.conflicts = 0,
  });

  final int uploaded;
  final int downloaded;
  final int conflicts;
}

class ProductSyncService {
  static const defaultStoreId = 'default';

  final Database _db;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final String _storeId;
  Future<ProductSyncSummary>? _inFlight;

  ProductSyncService(
    this._db, {
    String storeId = defaultStoreId,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _storeId = storeId,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> get _storeRef =>
      _firestore.collection('stores').doc(_storeId);

  Future<ProductSyncSummary> sync() {
    final current = _inFlight;
    if (current != null) return current;

    final task = _sync();
    _inFlight = task;
    return task.whenComplete(() {
      if (identical(_inFlight, task)) _inFlight = null;
    });
  }

  Future<ProductSyncSummary> _sync() async {
    if (_auth.currentUser == null) return const ProductSyncSummary();

    var uploaded = 0;
    var conflicts = 0;

    final queued = await _db.query(
      'pending_changes',
      columns: [
        'id',
        'entity_id',
        'payload_json',
        'base_version',
        'queued_at_utc_ms',
      ],
      where: 'entity_type = ? AND status = ?',
      whereArgs: ['product', 'pending'],
      orderBy: 'queued_at_utc_ms',
    );

    for (final row in queued) {
      final result = await _upload(row);
      if (result.conflict) {
        await _markConflict(row);
        conflicts++;
      } else {
        await _acknowledgeUpload(row, serverVersion: result.version);
        uploaded++;
      }
    }

    final pull = await _pullRemoteProducts();
    return ProductSyncSummary(
      uploaded: uploaded,
      downloaded: pull.downloaded,
      conflicts: conflicts + pull.conflicts,
    );
  }

  Future<_UploadOutcome> _upload(Map<String, Object?> row) async {
    final queueId = row['id'] as String;
    final productId = row['entity_id'] as String;
    final payloadJson = row['payload_json'] as String;
    final decoded = jsonDecode(payloadJson);

    if (decoded is! Map) {
      throw const FormatException('Queued product data is not a JSON object.');
    }

    final fields = Map<String, dynamic>.from(decoded);
    final rawOperationId = fields.remove('_sync_operation_id');
    final operationId = rawOperationId is String
        ? rawOperationId
        : '$queueId:${row['queued_at_utc_ms']}';

    if (fields['id'] != productId) {
      throw const FormatException('Queued product ID does not match its row.');
    }

    final barcode = fields['barcode'];
    if (barcode is! String || barcode.trim().isEmpty) {
      throw const FormatException('Queued product has no barcode.');
    }

    final rawBaseVersion = row['base_version'];
    final baseVersion = rawBaseVersion == null
        ? null
        : _readVersion(rawBaseVersion);

    final productRef = _storeRef.collection('products').doc(productId);
    final barcodeRef = _barcodeIndexRef(barcode);

    return _firestore.runTransaction<_UploadOutcome>((transaction) async {
      final remote = await transaction.get(productRef);
      final remoteFields = remote.data() ?? <String, dynamic>{};
      final remoteVersion = remote.exists
          ? _readVersion(remoteFields['version'])
          : 0;

      final barcodeIndex = await transaction.get(barcodeRef);
      final barcodeOwner = barcodeIndex.data()?['product_id'];

      if (barcodeIndex.exists && barcodeOwner != productId) {
        return _UploadOutcome.conflict(remoteVersion);
      }

      // A retry after a successful cloud write but before the local acknowledgement.
      if (remote.exists &&
          remoteFields['_last_sync_operation_id'] == operationId &&
          _matchesFields(remoteFields, fields)) {
        return _UploadOutcome.success(remoteVersion);
      }

      final baseVersionMatches = baseVersion == null
          ? !remote.exists
          : remote.exists && remoteVersion == baseVersion;

      if (!baseVersionMatches) {
        return _UploadOutcome.conflict(remoteVersion);
      }

      final previousBarcode = remoteFields['barcode'];
      DocumentSnapshot<Map<String, dynamic>>? previousBarcodeIndex;
      DocumentReference<Map<String, dynamic>>? previousBarcodeRef;

      if (remote.exists &&
          previousBarcode is String &&
          previousBarcode != barcode) {
        previousBarcodeRef = _barcodeIndexRef(previousBarcode);
        previousBarcodeIndex = await transaction.get(previousBarcodeRef);

        final previousOwner = previousBarcodeIndex.data()?['product_id'];
        if (previousBarcodeIndex.exists && previousOwner != productId) {
          return _UploadOutcome.conflict(remoteVersion);
        }
      }

      final nextVersion = remoteVersion + 1;
      transaction.set(productRef, {
        ...fields,
        'version': nextVersion,
        '_last_sync_operation_id': operationId,
        'updated_at': FieldValue.serverTimestamp(),
      });
      transaction.set(barcodeRef, {'product_id': productId});

      if (previousBarcodeIndex?.exists == true && previousBarcodeRef != null) {
        transaction.delete(previousBarcodeRef);
      }

      return _UploadOutcome.success(nextVersion);
    });
  }

  Future<void> _acknowledgeUpload(
    Map<String, Object?> queuedRow, {
    required int serverVersion,
  }) async {
    final queueId = queuedRow['id'] as String;
    final productId = queuedRow['entity_id'] as String;
    final sentPayload = queuedRow['payload_json'] as String;

    await _db.transaction((tx) async {
      await tx.update(
        'products',
        {'server_version': serverVersion},
        where: 'id = ?',
        whereArgs: [productId],
      );

      final currentRows = await tx.query(
        'pending_changes',
        columns: ['payload_json', 'status'],
        where: 'id = ?',
        whereArgs: [queueId],
        limit: 1,
      );

      if (currentRows.isEmpty || currentRows.single['status'] != 'pending') {
        return;
      }

      if (currentRows.single['payload_json'] == sentPayload) {
        await tx.delete(
          'pending_changes',
          where: 'id = ?',
          whereArgs: [queueId],
        );
      } else {
        // A newer local edit replaced the queued payload while this upload ran.
        await tx.update(
          'pending_changes',
          {'base_version': serverVersion},
          where: 'id = ?',
          whereArgs: [queueId],
        );
      }
    });
  }

  Future<void> _markConflict(Map<String, Object?> queuedRow) async {
    final queueId = queuedRow['id'] as String;
    final sentPayload = queuedRow['payload_json'] as String;

    await _db.transaction((tx) async {
      final currentRows = await tx.query(
        'pending_changes',
        columns: ['payload_json', 'status'],
        where: 'id = ?',
        whereArgs: [queueId],
        limit: 1,
      );

      if (currentRows.isNotEmpty &&
          currentRows.single['status'] == 'pending' &&
          currentRows.single['payload_json'] == sentPayload) {
        await tx.update(
          'pending_changes',
          {'status': 'conflict'},
          where: 'id = ?',
          whereArgs: [queueId],
        );
      }
    });
  }

  Future<({int downloaded, int conflicts})> _pullRemoteProducts() async {
    final snapshot = await _storeRef.collection('products').get();
    var downloaded = 0;
    var pullConflicts = 0;

    for (final document in snapshot.docs) {
      final remote = document.data();
      final fields = _localFields(document.id, remote);

      await _db.transaction((tx) async {
        final pending = await tx.query(
          'pending_changes',
          columns: ['id'],
          where: 'entity_type = ? AND entity_id = ?',
          whereArgs: ['product', document.id],
          limit: 1,
        );

        if (pending.isNotEmpty) return;

        final barcodeMatch = await tx.query(
          'products',
          columns: ['id'],
          where: 'barcode = ?',
          whereArgs: [fields['barcode']],
          limit: 1,
        );

        if (barcodeMatch.isNotEmpty &&
            barcodeMatch.single['id'] != document.id) {
          await tx.insert('pending_changes', {
            'id': 'remote-product-conflict:${document.id}',
            'entity_type': 'product',
            'entity_id': document.id,
            'operation': 'upsert',
            'payload_json': jsonEncode(fields),
            'base_version': fields['server_version'] as int,
            'queued_at_utc_ms': DateTime.now().millisecondsSinceEpoch,
            'status': 'conflict',
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
          pullConflicts++;
          return;
        }

        final existing = await tx.query(
          'products',
          columns: ['server_version'],
          where: 'id = ?',
          whereArgs: [document.id],
          limit: 1,
        );

        final localVersion = existing.isEmpty
            ? null
            : existing.single['server_version'] as int;
        final remoteVersion = fields['server_version'] as int;

        if (localVersion != null && localVersion > remoteVersion) {
          return;
        }

        if (existing.isEmpty) {
          await tx.insert('products', fields);
        } else {
          await tx.update(
            'products',
            fields,
            where: 'id = ?',
            whereArgs: [document.id],
          );
        }
        downloaded++;
      });
    }

    return (downloaded: downloaded, conflicts: pullConflicts);
  }

  Map<String, Object?> _localFields(
    String documentId,
    Map<String, dynamic> remote,
  ) {
    final barcode = remote['barcode'];
    final name = remote['name'];
    final price = remote['price_piastres'];
    final threshold = remote['low_stock_threshold'] ?? 0;

    if (barcode is! String ||
        barcode.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      throw const FormatException(
        'Remote product is missing its barcode or name.',
      );
    }

    if (price is! num || price <= 0 || price.toInt() != price) {
      throw const FormatException('Remote product has an invalid price.');
    }

    if (threshold is! num || threshold < 0 || threshold.toInt() != threshold) {
      throw const FormatException(
        'Remote product has an invalid stock threshold.',
      );
    }

    return {
      'id': documentId,
      'barcode': barcode,
      'name': name,
      'brand': _optionalText(remote['brand']),
      'image_url': _optionalText(remote['image_url']),
      'category': _optionalText(remote['category']),
      'price_piastres': price.toInt(),
      'low_stock_threshold': threshold.toInt(),
      'server_version': _readVersion(remote['version']),
    };
  }

  DocumentReference<Map<String, dynamic>> _barcodeIndexRef(String barcode) {
    final key = base64Url.encode(utf8.encode(barcode));
    return _storeRef.collection('product_barcodes').doc(key);
  }

  static int _readVersion(Object? value) {
    if (value == null) return 0;
    if (value is num && value >= 0 && value.toInt() == value) {
      return value.toInt();
    }
    throw const FormatException('Firestore product version is invalid.');
  }

  static String? _optionalText(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    throw const FormatException('Remote product contains invalid text data.');
  }

  static bool _matchesFields(
    Map<String, dynamic> remote,
    Map<String, dynamic> local,
  ) {
    return local.entries.every((entry) => remote[entry.key] == entry.value);
  }
}

class _UploadOutcome {
  const _UploadOutcome(this.version, this.conflict);

  const _UploadOutcome.success(int version) : this(version, false);
  const _UploadOutcome.conflict(int version) : this(version, true);

  final int version;
  final bool conflict;
}
