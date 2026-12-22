import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Database SQLite di perangkat. Menyimpan salinan data dari Supabase
/// supaya aplikasi tetap bisa dibuka dan dipakai tanpa koneksi.
class LocalDbService extends GetxService {
  static const _dbName = 'dompet_sync.db';
  static const _dbVersion = 2;

  late final Database db;

  Future<LocalDbService> init() async {
    final dir = await getDatabasesPath();
    db = await openDatabase(
      p.join(dir, _dbName),
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return this;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        icon TEXT NOT NULL,
        color TEXT NOT NULL,
        monthly_limit REAL,
        sync_status TEXT NOT NULL DEFAULT 'synced'
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        category_id TEXT,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        title TEXT NOT NULL,
        note TEXT,
        merchant TEXT,
        channel TEXT NOT NULL,
        source TEXT NOT NULL,
        reference_no TEXT,
        occurred_at TEXT NOT NULL,
        updated_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'synced'
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_user_date ON transactions (user_id, occurred_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_reference ON transactions (user_id, reference_no)',
    );
  }

  Future<void> _onUpgrade(Database db, int from, int to) async {
    if (from < 2) {
      await db.execute(
        "ALTER TABLE categories ADD COLUMN sync_status TEXT NOT NULL DEFAULT 'synced'",
      );
    }
  }

  /// Dipanggil saat logout agar data akun sebelumnya tidak tertinggal.
  Future<void> clearAll() async {
    await db.delete('transactions');
    await db.delete('categories');
  }
}
