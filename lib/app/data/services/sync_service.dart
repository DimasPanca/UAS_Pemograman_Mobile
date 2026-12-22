import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/utils/app_exception.dart';
import '../repositories/category_repository.dart';
import '../repositories/transaction_repository.dart';
import 'local_db_service.dart';

/// Mengatur pemuatan data awal dan sinkronisasi dengan server.
class SyncService extends GetxService {
  CategoryRepository get _categories => Get.find<CategoryRepository>();
  TransactionRepository get _transactions => Get.find<TransactionRepository>();

  final isSyncing = false.obs;
  final isOffline = false.obs;
  final lastError = RxnString();
  final lastSyncedAt = Rxn<DateTime>();

  /// Tampilkan data lokal secepatnya, lalu perbarui dari server.
  Future<void> bootstrap() async {
    await _categories.loadLocal();
    await _transactions.loadLocal();
    await refreshAll();
  }

  /// Mengembalikan true jika sinkronisasi berhasil.
  Future<bool> refreshAll() async {
    if (isSyncing.value) return false;
    isSyncing.value = true;
    try {
      await _categories.refreshRemote();
      await _transactions.refreshRemote();
      isOffline.value = false;
      lastError.value = null;
      lastSyncedAt.value = DateTime.now();
      return true;
    } catch (e) {
      isOffline.value = ErrorMapper.isNetworkError(e);
      lastError.value = ErrorMapper.message(e);
      debugPrint('[SyncService] $e');
      return false;
    } finally {
      isSyncing.value = false;
    }
  }

  /// Bersihkan data lokal saat pengguna keluar.
  Future<void> clearLocalData() async {
    _categories.clear();
    _transactions.clear();
    await Get.find<LocalDbService>().clearAll();
    lastSyncedAt.value = null;
  }
}
