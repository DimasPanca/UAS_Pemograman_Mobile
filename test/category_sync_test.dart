import 'package:dompet_sync/app/data/models/category_model.dart';
import 'package:dompet_sync/app/data/services/category_sync_plan.dart';
import 'package:flutter_test/flutter_test.dart';

CategoryModel cat(String id, String name, {double? limit}) => CategoryModel(
      id: id,
      userId: 'u',
      name: name,
      type: 'expense',
      icon: 'category',
      color: '#6366F1',
      monthlyLimit: limit,
    );

CategorySyncPlan plan({
  required List<(CategoryModel, String)> local,
  List<CategoryModel> remote = const [],
  Set<String> used = const {},
}) =>
    CategorySyncPlan.of(local: local, remote: remote, usedIds: used);

void main() {
  test('server masih kosong: semua kategori bawaan dikirim', () {
    final p = plan(local: [
      (cat('a', 'Makan'), CategorySync.seed),
      (cat('b', 'Belanja'), CategorySync.seed),
    ]);
    expect(p.push.map((c) => c.id), ['a', 'b']);
    expect(p.drop, isEmpty);
  });

  test('server sudah punya kategori: bawaan memakai id dari server', () {
    final p = plan(
      local: [
        (cat('a', 'Makan'), CategorySync.seed),
        (cat('b', 'Hiburan'), CategorySync.seed),
      ],
      remote: [cat('s1', 'makan')],
    );
    expect(p.remap, {'a': 's1'});
    expect(p.push, isEmpty);
    // Hiburan pernah dihapus pengguna di HP lain, jadi tidak dibuat lagi.
    expect(p.drop, ['b']);
  });

  test('bawaan yang sudah dipakai transaksi tidak dibuang', () {
    final p = plan(
      local: [(cat('b', 'Hiburan'), CategorySync.seed)],
      remote: [cat('s1', 'Makan')],
      used: {'b'},
    );
    expect(p.push.single.id, 'b');
    expect(p.drop, isEmpty);
  });

  test('perubahan offline dikirim, termasuk anggaran pada id server', () {
    final p = plan(
      local: [
        (cat('a', 'Makan', limit: 500000), CategorySync.pending),
        (cat('n', 'Kopi'), CategorySync.pending),
        (cat('s2', 'Belanja'), CategorySync.synced),
      ],
      remote: [cat('s1', 'Makan'), cat('s2', 'Belanja')],
    );
    expect(p.remap, {'a': 's1'});
    expect(p.push.map((c) => (c.id, c.monthlyLimit)), [
      ('s1', 500000),
      ('n', null),
    ]);
  });

  test('kategori yang dihapus saat offline ikut dihapus di server', () {
    final p = plan(
      local: [(cat('s1', 'Makan'), CategorySync.deleted)],
      remote: [cat('s1', 'Makan')],
    );
    expect(p.deletes, ['s1']);
    expect(p.push, isEmpty);
  });
}
