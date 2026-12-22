import 'package:get/get.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_routes.dart';

/// Mengatur tab bawah (bottom navigation) dan pemuatan data awal.
class ShellController extends GetxController {
  static const homeTab = 0;
  static const transactionsTab = 1;
  static const profileTab = 2;

  final _sync = Get.find<SyncService>();
  final currentIndex = homeTab.obs;

  bool get showAddButton =>
      currentIndex.value == homeTab || currentIndex.value == transactionsTab;

  @override
  void onReady() {
    super.onReady();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _sync.bootstrap();
    if (_sync.isOffline.value) {
      AppSnackbar.info(
        'Menampilkan data yang tersimpan di perangkat.',
        title: 'Mode offline',
      );
    }
  }

  void changeTab(int index) => currentIndex.value = index;

  void addTransaction() => Get.toNamed(AppRoutes.transactionForm);
}
