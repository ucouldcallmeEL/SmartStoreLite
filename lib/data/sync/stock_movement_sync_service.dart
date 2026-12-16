import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'dart:convert';

enum UploadResult { uploaded, conflict }

enum DownloadResult { inserted, alreadyHad, conflict, skipped }

class MovementSyncSummary {
  const MovementSyncSummary({
    this.uploaded = 0,
    this.downloaded = 0,
    this.conflicts = 0,
  });

  final int uploaded;
  final int downloaded;
  final int conflicts;
}

class StockMovementSyncService {
  StockMovementSyncService(
    this._db, {
    String storeId = 'default',
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _storeId = storeId,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final Database _db;
  final String _storeId;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static const _movementFields = [
    'id',
    'product_id',
    'type',
    'from_location_id',
    'to_location_id',
    'quantity',
    'user_id',
    'occurred_at_utc_ms',
  ];

  CollectionReference<Map<String, dynamic>> get _remoteMovements => _firestore
      .collection('stores')
      .doc(_storeId)
      .collection('stock_movements');

  Future<MovementSyncSummary> sync() async {
    if (_auth.currentUser == null) return const MovementSyncSummary();

    var uploaded = 0;
    var conflicts = 0;

    final queued = await _db.query(
      'pending_changes',
      columns: ['id', 'entity_id', 'payload_json'],
      where: 'entity_type = ? AND status = ?',
      whereArgs: ['stock_movement', 'pending'],
      orderBy: 'queued_at_utc_ms',
    );

    for (final row in queued) {
      final queueId = row['id'] as String;
      final movementId = row['entity_id'] as String;
      final movement = _decodePayload(row['payload_json'] as String);

      if (movement == null || movement['id'] != movementId) {
        await _markConflict(queueId, movementId);
        conflicts++;
        continue;
      }

      final result = await _upload(movement);

      if (result == UploadResult.uploaded) {
        await _markUploaded(queueId, movementId);
        uploaded++;
      } else {
        await _markConflict(queueId, movementId);
        conflicts++;
      }
    }

    final download = await _download();

    return MovementSyncSummary(
      uploaded: uploaded,
      downloaded: download.downloaded,
      conflicts: conflicts + download.conflicts,
    );
  }

  Future<MovementSyncSummary> _download() async {
    final snapshot = await _remoteMovements.get();
    var downloaded = 0;
    var conflicts = 0;

    for (final doc in snapshot.docs) {
      final movement = _fromRemote(doc.id, doc.data());
      if (movement == null) continue;

      final DownloadResult result;
      try {
        result = await _saveDownloaded(movement);
      } on DatabaseException {
        continue;
      }

      if (result == DownloadResult.inserted) downloaded++;
      if (result == DownloadResult.conflict) conflicts++;
    }

    return MovementSyncSummary(downloaded: downloaded, conflicts: conflicts);
  }

  static Map<String, dynamic>? _decodePayload(String json) {
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static Map<String, Object?>? _fromRemote(
    String docId,
    Map<String, dynamic> data,
  ) {
    final movement = {for (final field in _movementFields) field: data[field]};
    movement['id'] = docId;

    final looksValid =
        movement['product_id'] is String &&
        movement['type'] is String &&
        movement['user_id'] is String &&
        movement['quantity'] is int &&
        movement['occurred_at_utc_ms'] is int;

    return looksValid ? movement : null;
  }

  Future<UploadResult> _upload(Map<String, dynamic> movement) {
    final docRef = _remoteMovements.doc(movement['id'] as String);

    return _firestore.runTransaction((transaction) async {
      final remote = await transaction.get(docRef);

      if (!remote.exists) {
        transaction.set(docRef, {
          ...movement,
          'uploaded_at': FieldValue.serverTimestamp(),
        });
        return UploadResult.uploaded;
      }

      if (_isSameMovement(remote.data()!, movement)) {
        return UploadResult.uploaded;
      }

      return UploadResult.conflict;
    });
  }

  Future<void> _markUploaded(String queueId, String movementId) {
    return _db.transaction((tx) async {
      await tx.delete('pending_changes', where: 'id = ?', whereArgs: [queueId]);
      await tx.update(
        'stock_movements',
        {'sync_status': 'synced'},
        where: 'id = ?',
        whereArgs: [movementId],
      );
    });
  }

  Future<void> _markConflict(String queueId, String movementId) {
    return _db.transaction((tx) async {
      await tx.update(
        'pending_changes',
        {'status': 'conflict'},
        where: 'id = ?',
        whereArgs: [queueId],
      );
      await tx.update(
        'stock_movements',
        {'sync_status': 'conflict'},
        where: 'id = ?',
        whereArgs: [movementId],
      );
    });
  }

  Future<DownloadResult> _saveDownloaded(Map<String, Object?> movement) {
    final id = movement['id'] as String;

    return _db.transaction((tx) async {
      final existing = await tx.query(
        'stock_movements',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        if (_isSameMovement(existing.single, movement)) {
          return DownloadResult.alreadyHad;
        }
        await tx.update(
          'stock_movements',
          {'sync_status': 'conflict'},
          where: 'id = ?',
          whereArgs: [id],
        );
        await tx.update(
          'pending_changes',
          {'status': 'conflict'},
          where: 'id = ?',
          whereArgs: ['stock_movement:$id'],
        );
        return DownloadResult.conflict;
      }

      final product = await tx.query(
        'products',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [movement['product_id']],
        limit: 1,
      );
      if (product.isEmpty) return DownloadResult.skipped;

      await tx.insert('users', {
        'id': movement['user_id'],
        'role': 'Staff',
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      for (final column in ['from_location_id', 'to_location_id']) {
        final locationId = movement[column] as String?;
        if (locationId != null) {
          await tx.insert('locations', {
            'id': locationId,
            'name': 'Unknown location ($locationId)',
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }

      await tx.insert('stock_movements', {
        ...movement,
        'sync_status': 'synced',
      });
      return DownloadResult.inserted;
    });
  }

  static bool _isSameMovement(Map<String, dynamic> a, Map<String, dynamic> b) {
    return _movementFields.every((field) => a[field] == b[field]);
  }
}
