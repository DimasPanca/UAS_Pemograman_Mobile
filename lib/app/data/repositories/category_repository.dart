import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/default_categories.dart';
import '../../core/utils/collection_ext.dart';
import '../models/category_model.dart';
import '../services/auth_service.dart';
import '../services/category_sync_plan.dart';
import '../services/local_db_service.dart';
import 'transaction_repository.dart';

/// Sumber data kategori dengan pola offline-first: perubahan ditulis ke SQLite
/// lebih dulu, lalu dikirim ke Supabase saat online.
class CategoryRepository extends GetxService {
  static const _table = 'categories';

  final categories = <CategoryModel>[].obs;
  final _uuid = const Uuid();

  SupabaseClient get _client => Supabase.instance.client;
  Database get _db => Get.find<LocalDbService>().db;
  String get _uid => Get.find<AuthService>().userId;

  List<CategoryModel> byType(String type) =>
      categories.where((c) => c.type == type).toList();

  CategoryModel? byId(String? id) =>
      id == null ? null : categories.findFirst((c) => c.id == id);

  CategoryModel? byName(String name, String type) {
    final lower = name.toLowerCase();
    return categories
        .findFirst((c) => c.type == type && c.name.toLowerCase() == lower);
  }

  String newId() => _uuid.v4();

  /// Baca dari SQLite. Akun baru langsung mendapat kategori bawaan supaya
  /// aplikasi bisa dipakai tanpa menunggu server.
  Future<void> loadLocal() async {
    var rows = await _localRows();
    if (rows.isEmpty) {
      await _seedDefaults(_uid);
      rows = await _localRows();
    }
    categories.assignAll(
      _sorted([
        for (final r in rows)
          if (r['sync_status'] != CategorySync.deleted)
            CategoryModel.fromMap(r),
      ]),
    );
  }

  /// Kirim perubahan yang tertunda lalu samakan isi SQLite dengan server.
  Future<void> refreshRemote() async {
    final uid = _uid;
    var remote = await _fetchRemote(uid);
    final used = await _db.query(
      'transactions',
      columns: ['category_id'],
      where: 'user_id = ? AND category_id IS NOT NULL',
      whereArgs: [uid],
      distinct: true,
    );

    final plan = CategorySyncPlan.of(
      local: [
        for (final r in await _localRows())
          (CategoryModel.fromMap(r), r['sync_status'] as String),
      ],
      remote: remote,
      usedIds: {for (final r in used) r['category_id'] as String},
    );

    for (final id in plan.deletes) {
      await _client.from(_table).delete().eq('id', id);
    }
    if (plan.push.isNotEmpty) {
      await _client
          .from(_table)
          .upsert(plan.push.map((c) => c.toMap()).toList());
    }
    if (plan.changesServer) remote = await _fetchRemote(uid);

    await _db.transaction((txn) async {
      for (final MapEntry(key: from, value: to) in plan.remap.entries) {
        await txn.update(
          'transactions',
          {'category_id': to},
          where: 'category_id = ?',
          whereArgs: [from],
        );
      }
      final settled = {
        ...plan.deletes,
        ...plan.drop,
        ...plan.remap.keys,
        ...plan.push.map((c) => c.id),
      };
      for (final id in settled) {
        await txn.delete(_table, where: 'id = ?', whereArgs: [id]);
      }
      await txn.delete(
        _table,
        where: 'user_id = ? AND sync_status = ?',
        whereArgs: [uid, CategorySync.synced],
      );
      for (final c in remote) {
        await txn.insert(
          _table,
          _localMap(c, CategorySync.synced),
          // Jangan timpa data lokal yang masih pending.
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    });

    await loadLocal();
    if (plan.remap.isNotEmpty) {
      await Get.find<TransactionRepository>().loadLocal();
    }
  }

  /// Tambah atau ubah kategori. Mengembalikan true jika langsung tersinkron.
  Future<bool> save(CategoryModel category) async {
    await _putLocal(category, CategorySync.pending);
    final list = categories.where((c) => c.id != category.id).toList()
      ..add(category);
    categories.assignAll(_sorted(list));

    try {
      await _client.from(_table).upsert(category.toMap());
      await _putLocal(category, CategorySync.synced);
      return true;
    } catch (e) {
      debugPrint('[CategoryRepository] simpan tertunda: $e');
      return false;
    }
  }

  /// Hapus kategori. Mengembalikan true jika langsung terhapus di server.
  Future<bool> delete(String id) async {
    await _db.transaction((txn) async {
      await txn.update(
        _table,
        {'sync_status': CategorySync.deleted},
        where: 'id = ?',
        whereArgs: [id],
      );
      await txn.update(
        'transactions',
        {'category_id': null},
        where: 'category_id = ?',
        whereArgs: [id],
      );
    });
    categories.removeWhere((c) => c.id == id);
    Get.find<TransactionRepository>().detachCategory(id);

    try {
      await _client.from(_table).delete().eq('id', id);
      await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
      return true;
    } catch (e) {
      debugPrint('[CategoryRepository] hapus tertunda: $e');
      return false;
    }
  }

  void clear() => categories.clear();

  Future<List<Map<String, dynamic>>> _localRows() =>
      _db.query(_table, where: 'user_id = ?', whereArgs: [_uid]);

  Future<List<CategoryModel>> _fetchRemote(String uid) async {
    final rows = await _client.from(_table).select().eq('user_id', uid);
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<void> _seedDefaults(String uid) async {
    final batch = _db.batch();
    for (final d in DefaultCategories.all) {
      final c = CategoryModel(
        id: newId(),
        userId: uid,
        name: d.name,
        type: d.type,
        icon: d.icon,
        color: d.color,
      );
      batch.insert(_table, _localMap(c, CategorySync.seed));
    }
    await batch.commit(noResult: true);
  }

  Future<void> _putLocal(CategoryModel c, String status) => _db.insert(
        _table,
        _localMap(c, status),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Map<String, dynamic> _localMap(CategoryModel c, String status) =>
      {...c.toMap(), 'sync_status': status};

  List<CategoryModel> _sorted(Iterable<CategoryModel> items) {
    final list = items.toList()
      ..sort((a, b) {
        // "Lainnya" selalu di akhir.
        final aOther = a.name == 'Lainnya' ? 1 : 0;
        final bOther = b.name == 'Lainnya' ? 1 : 0;
        if (aOther != bOther) return aOther - bOther;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return list;
  }
}
