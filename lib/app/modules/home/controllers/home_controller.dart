import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/bank_import_service.dart';
import '../../../data/services/finance_analytics.dart';
import '../../../data/services/gmail_service.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_routes.dart';
import '../../shell/controllers/shell_controller.dart';

class HomeController extends GetxController {
  final _auth = Get.find<AuthService>();
  final _txRepo = Get.find<TransactionRepository>();
  final _catRepo = Get.find<CategoryRepository>();
  final _sync = Get.find<SyncService>();
  final _gmail = Get.find<GmailService>();
  final _import = Get.find<BankImportService>();

  SyncService get sync => _sync;
  GmailService get gmail => _gmail;
  BankImportService get importer => _import;

  String get greeting => Fmt.greeting();
  String get displayName => _auth.displayName;
  String? get avatarUrl => _auth.avatarUrl;

  FinanceAnalytics get _analytics =>
      FinanceAnalytics(_txRepo.transactions, _catRepo.byId);

  DateTime get _monthStart {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  DateTime get _monthEnd {
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1);
  }

  double get income => _analytics.totalIncome(_monthStart, _monthEnd);
  double get expense => _analytics.totalExpense(_monthStart, _monthEnd);
  double get balance => income - expense;

  /// Pengeluaran 14 hari terakhir untuk sparkline di kartu saldo.
  List<double> get last14Days => _analytics.lastDaysExpense(14);

  List<CategorySlice> get categorySlices =>
      _analytics.expenseByCategory(_monthStart, _monthEnd);

  List<BudgetStatus> get budgets =>
      _analytics.budgets(_catRepo.categories, DateTime.now());

  double get averageDaily =>
      _analytics.averageDailyExpense(_monthStart, _monthEnd);

  int get gmailCountThisMonth => _txRepo.transactions
      .where((t) =>
          t.isFromGmail &&
          !t.occurredAt.isBefore(_monthStart) &&
          t.occurredAt.isBefore(_monthEnd))
      .length;

  List<TransactionModel> get recent => _txRepo.transactions.take(5).toList();

  CategoryModel? categoryOf(String? id) => _catRepo.byId(id);

  Future<void> refreshData() async {
    await _sync.refreshAll();
    if (_gmail.isConnected) {
      try {
        await _import.run(interactive: false);
      } catch (e) {
        AppSnackbar.error(ErrorMapper.message(e));
      }
    }
  }

  void openDetail(TransactionModel t) =>
      Get.toNamed(AppRoutes.transactionDetail, arguments: t.id);

  void addIncome() =>
      Get.toNamed(AppRoutes.transactionForm, arguments: 'income');

  void addExpense() =>
      Get.toNamed(AppRoutes.transactionForm, arguments: 'expense');

  void openGmailSync() => Get.toNamed(AppRoutes.gmailSync);

  void openCategories() => Get.toNamed(AppRoutes.categories);

  void seeAll() =>
      Get.find<ShellController>().changeTab(ShellController.transactionsTab);

  void openStatistics() =>
      Get.find<ShellController>().changeTab(ShellController.statisticsTab);
}
