import '../models/category_model.dart';

/// Status kategori di perangkat.
class CategorySync {
  CategorySync._();

  static const synced = 'synced';
  static const pending = 'pending';
  static const deleted = 'deleted';

  /// Kategori bawaan yang dibuat di perangkat dan belum dikirim ke server.
  static const seed = 'seed';
}

/// Menentukan apa yang harus dikirim, dihapus, atau disamakan saat kategori
/// di perangkat bertemu kategori di server.
class CategorySyncPlan {
  CategorySyncPlan._();

  factory CategorySyncPlan.of({
    required List<(CategoryModel, String)> local,
    required List<CategoryModel> remote,
    required Set<String> usedIds,
  }) {
    final plan = CategorySyncPlan._();
    plan.deletes.addAll([
      for (final (c, status) in local)
        if (status == CategorySync.deleted) c.id,
    ]);

    final server = <String, String>{
      for (final c in remote)
        if (!plan.deletes.contains(c.id)) _key(c): c.id,
    };

    for (final (c, status) in local) {
      final isSeed = status == CategorySync.seed;
      if (!isSeed && status != CategorySync.pending) continue;

      final serverId = server[_key(c)];
      if (serverId != null) {
        if (serverId != c.id) plan.remap[c.id] = serverId;
        if (!isSeed) plan.push.add(c.copyWith(id: serverId));
      } else if (!isSeed || remote.isEmpty || usedIds.contains(c.id)) {
        plan.push.add(c);
      } else {
        plan.drop.add(c.id);
      }
    }
    return plan;
  }

  static String _key(CategoryModel c) => '${c.type}|${c.name.toLowerCase()}';

  /// Kategori yang dikirim ke server.
  final push = <CategoryModel>[];

  /// Id yang dihapus di server.
  final deletes = <String>[];

  /// Kategori bawaan yang tidak diperlukan lagi di perangkat.
  final drop = <String>[];

  /// Id di perangkat -> id di server untuk kategori dengan nama yang sama.
  final remap = <String, String>{};

  bool get changesServer => push.isNotEmpty || deletes.isNotEmpty;
}
