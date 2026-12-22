import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction_model.dart';
import '../services/auth_service.dart';
import '../services/local_db_service.dart';

/// Sumber data transaksi dengan pola offline-first:
/// 1. Semua perubahan ditulis ke SQLite lebih dulu (status pending).
/// 2. Lalu dikirim ke Supabase. Jika berhasil, status menjadi synced.
/// 3. Jika gagal karena offline, data dikirim ulang saat sinkron berikutnya.
class TransactionRepository extends GetxService {
  static const _table = 'transactions';

  /// Semua transaksi aktif milik pengguna, urut dari yang terbaru.
  final transactions = <TransactionModel>[].obs;
  final _uuid = const Uuid();

  SupabaseClient get _client => Supabase.instance.client;
  Database get _db => Get.find<LocalDbService>().db;
  String get _uid => Get.find<AuthService>().userId;

  String newId() => _uuid.v4();

  int get pendingCount => transactions.where((t) => !t.isSynced).length;

  Future<void> loadLocal() async {
    final rows = await _db.query(
      _table,
      where: 'user_id = ? AND sync_status != ?',
      whereArgs: [_uid, SyncStatus.deleted],
      orderBy: 'occurred_at DESC',
    );
    transactions.assignAll(rows.map(TransactionModel.fromMap));
  }

  /// Kirim perubahan yang tertunda lalu ambil data terbaru dari server.
  Future<void> refreshRemote() async {
    final uid = _uid;
    await _pushPending(uid);

    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', uid)
        .order('occurred_at', ascending: false);
    final remote = rows.map(TransactionModel.fromMap).toList();

    await _db.transaction((txn) async {
      await txn.delete(
        _table,
        where: 'user_id = ? AND sync_status = ?',
        whereArgs: [uid, SyncStatus.synced],
      );
      for (final t in remote) {
        await txn.insert(
          _table,
          t.copyWith(syncStatus: SyncStatus.synced).toLocalMap(),
          // Jangan timpa data lokal yang masih pending.
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });
    await loadLocal();
  }

  Future<void> _pushPending(String uid) async {
    final rows = await _db.query(
      _table,
      where: 'user_id = ? AND sync_status != ?',
      whereArgs: [uid, SyncStatus.synced],
    );
    for (final row in rows) {
      final t = TransactionModel.fromMap(row);
      if (t.syncStatus == SyncStatus.deleted) {
        await _client.from(_table).delete().eq('id', t.id);
        await _db.delete(_table, where: 'id = ?', whereArgs: [t.id]);
        continue;
      }
      try {
        await _client.from(_table).upsert(t.toRemoteMap());
        await _markSynced(t.id);
      } on PostgrestException catch (e) {
        // 23505: transaksi dengan nomor referensi yang sama sudah ada di server.
        if (e.code == '23505') {
          await _db.delete(_table, where: 'id = ?', whereArgs: [t.id]);
        } else {
          rethrow;
        }
      }
    }
  }

  /// Simpan transaksi baru atau perubahan.
  /// Mengembalikan true jika langsung tersinkron ke server.
  Future<bool> save(TransactionModel input) async {
    final item = input.copyWith(
      userId: _uid,
      updatedAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
    );
    await _db.insert(
      _table,
      item.toLocalMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _putInMemory(item);

    try {
      await _client.from(_table).upsert(item.toRemoteMap());
      await _markSynced(item.id);
      _putInMemory(item.copyWith(syncStatus: SyncStatus.synced));
      return true;
    } catch (e) {
      debugPrint('[TransactionRepository] simpan tertunda: $e');
      return false;
    }
  }

  /// Hapus transaksi. Mengembalikan true jika langsung terhapus di server.
  Future<bool> delete(String id) async {
    await _db.update(
      _table,
      {'sync_status': SyncStatus.deleted},
      where: 'id = ?',
      whereArgs: [id],
    );
    transactions.removeWhere((t) => t.id == id);

    try {
      await _client.from(_table).delete().eq('id', id);
      await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
      return true;
    } catch (e) {
      debugPrint('[TransactionRepository] hapus tertunda: $e');
      return false;
    }
  }

  /// Nomor referensi yang sudah tercatat, untuk mencegah impor ganda.
  Set<String> referenceNumbers() => transactions
      .map((t) => t.referenceNo)
      .whereType<String>()
      .toSet();

  /// Simpan banyak transaksi sekaligus (hasil impor email).
  /// Duplikat berdasarkan nomor referensi diabaikan oleh server.
  Future<bool> importMany(List<TransactionModel> items) async {
    if (items.isEmpty) return true;
    final uid = _uid;
    final now = DateTime.now();
    final prepared = items
        .map((t) => t.copyWith(
              userId: uid,
              updatedAt: now,
              syncStatus: SyncStatus.pending,
            ))
        .toList();

    await _db.transaction((txn) async {
      for (final t in prepared) {
        await txn.insert(
          _table,
          t.toLocalMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    final list = [...transactions, ...prepared]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    transactions.assignAll(list);

    try {
      await _client.from(_table).upsert(
            prepared.map((t) => t.toRemoteMap()).toList(),
            onConflict: 'user_id,reference_no',
            ignoreDuplicates: true,
          );
      await _db.update(
        _table,
        {'sync_status': SyncStatus.synced},
        where: 'id IN (${List.filled(prepared.length, '?').join(',')})',
        whereArgs: prepared.map((t) => t.id).toList(),
      );
      final ids = prepared.map((t) => t.id).toSet();
      final synced = transactions
          .map((t) => ids.contains(t.id)
              ? t.copyWith(syncStatus: SyncStatus.synced)
              : t)
          .toList();
      transactions.assignAll(synced);
      return true;
    } catch (e) {
      debugPrint('[TransactionRepository] impor tertunda: $e');
      return false;
    }
  }

  TransactionModel? byId(String id) {
    for (final t in transactions) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Dipanggil saat sebuah kategori dihapus.
  void detachCategory(String categoryId) {
    final updated = transactions
        .map((t) => t.categoryId == categoryId ? t.copyWith(clearCategory: true) : t)
        .toList();
    transactions.assignAll(updated);
  }

  void clear() => transactions.clear();

  Future<void> _markSynced(String id) async {
    await _db.update(
      _table,
      {'sync_status': SyncStatus.synced},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  void _putInMemory(TransactionModel item) {
    final list = transactions.where((t) => t.id != item.id).toList()
      ..add(item)
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    transactions.assignAll(list);
  }
}
