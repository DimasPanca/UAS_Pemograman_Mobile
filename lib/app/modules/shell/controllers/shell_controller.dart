import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/bank_import_service.dart';
import '../../../data/services/budget_watcher.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_routes.dart';

/// Mengatur tab bawah (bottom navigation), pemuatan data awal,
/// dan impor otomatis email BCA saat aplikasi dibuka kembali.
class ShellController extends GetxController with WidgetsBindingObserver {
  static const homeTab = 0;
  static const transactionsTab = 1;
  static const statisticsTab = 2;
  static const profileTab = 3;

  final _sync = Get.find<SyncService>();
  final _import = Get.find<BankImportService>();
  final _budget = Get.find<BudgetWatcher>();
  final _txRepo = Get.find<TransactionRepository>();

  final currentIndex = homeTab.obs;
  Worker? _budgetWorker;

  bool get showAddButton =>
      currentIndex.value == homeTab || currentIndex.value == transactionsTab;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    // Cek anggaran setiap kali daftar transaksi berubah.
    _budgetWorker = debounce(
      _txRepo.transactions,
      (_) => _budget.check(),
      time: const Duration(seconds: 2),
    );
  }

  @override
  void onReady() {
    super.onReady();
    _bootstrap();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _budgetWorker?.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _import.autoRun();
    }
  }

  Future<void> _bootstrap() async {
    await _sync.bootstrap();
    if (_sync.isOffline.value) {
      AppSnackbar.info(
        'Menampilkan data yang tersimpan di perangkat.',
        title: 'Mode offline',
      );
      return;
    }
    await _import.autoRun(minInterval: Duration.zero);
  }

  void changeTab(int index) => currentIndex.value = index;

  void addTransaction() => Get.toNamed(AppRoutes.transactionForm);
}
