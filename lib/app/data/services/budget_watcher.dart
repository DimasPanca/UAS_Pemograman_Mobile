import 'package:get/get.dart';

import '../repositories/category_repository.dart';
import '../repositories/transaction_repository.dart';
import 'finance_analytics.dart';
import 'notification_service.dart';
import 'storage_service.dart';

/// Memantau anggaran per kategori dan mengirim notifikasi
/// saat pemakaian mencapai 80% dan 100% (sekali per bulan per level).
class BudgetWatcher extends GetxService {
  TransactionRepository get _txRepo => Get.find<TransactionRepository>();
  CategoryRepository get _catRepo => Get.find<CategoryRepository>();
  NotificationService get _notifications => Get.find<NotificationService>();
  StorageService get _storage => Get.find<StorageService>();

  Future<void> check() async {
    final now = DateTime.now();
    final analytics = FinanceAnalytics(_txRepo.transactions, _catRepo.byId);
    final statuses = analytics.budgets(_catRepo.categories, now);

    for (var i = 0; i < statuses.length; i++) {
      final s = statuses[i];
      final level = s.isOver ? 100 : (s.isWarning ? 80 : 0);
      if (level == 0) continue;

      final key = 'budget_alert_${s.category.id}_${now.year}_${now.month}';
      final sent = _storage.getInt(key) ?? 0;
      if (sent >= level) continue;

      await _notifications.showBudgetAlert(
        index: i,
        category: s.category.name,
        percent: s.ratio,
      );
      await _storage.setInt(key, level);
    }
  }
}
