import 'package:get/get.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/default_categories.dart';
import '../../core/utils/collection_ext.dart';
import '../models/category_model.dart';
import '../services/auth_service.dart';
import '../services/local_db_service.dart';
import 'transaction_repository.dart';

/// Sumber data kategori. Membaca dari SQLite lebih dulu, lalu
/// memperbarui dari Supabase saat online.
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

  Future<void> loadLocal() async {
    final rows = await _db.query(
      _table,
      where: 'user_id = ?',
      whereArgs: [_uid],
    );
    categories.assignAll(_sorted(rows.map(CategoryModel.fromMap)));
  }

  Future<void> refreshRemote() async {
    final uid = _uid;
    var rows = await _client.from(_table).select().eq('user_id', uid);

    if (rows.isEmpty) {
      await _seedDefaults(uid);
      rows = await _client.from(_table).select().eq('user_id', uid);
    }

    final remote = rows.map(CategoryModel.fromMap).toList();
    await _db.transaction((txn) async {
      await txn.delete(_table, where: 'user_id = ?', whereArgs: [uid]);
      for (final c in remote) {
        await txn.insert(
          _table,
          c.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
    categories.assignAll(_sorted(remote));
  }

  Future<void> _seedDefaults(String uid) async {
    final items = DefaultCategories.all
        .map(
          (d) => CategoryModel(
            id: newId(),
            userId: uid,
            name: d.name,
            type: d.type,
            icon: d.icon,
            color: d.color,
          ).toMap(),
        )
        .toList();
    await _client.from(_table).upsert(
          items,
          onConflict: 'user_id,name,type',
          ignoreDuplicates: true,
        );
  }

  /// Tambah atau ubah kategori. Membutuhkan koneksi internet.
  Future<CategoryModel> save(CategoryModel category) async {
    await _client.from(_table).upsert(category.toMap());
    await _db.insert(
      _table,
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    final list = categories.where((c) => c.id != category.id).toList()
      ..add(category);
    categories.assignAll(_sorted(list));
    return category;
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
    await _db.update(
      'transactions',
      {'category_id': null},
      where: 'category_id = ?',
      whereArgs: [id],
    );
    categories.removeWhere((c) => c.id == id);
    Get.find<TransactionRepository>().detachCategory(id);
  }

  void clear() => categories.clear();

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
