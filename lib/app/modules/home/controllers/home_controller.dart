import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_routes.dart';
import '../../shell/controllers/shell_controller.dart';

class HomeController extends GetxController {
  final _auth = Get.find<AuthService>();
  final _txRepo = Get.find<TransactionRepository>();
  final _catRepo = Get.find<CategoryRepository>();
  final _sync = Get.find<SyncService>();

  SyncService get sync => _sync;

  String get greeting => Fmt.greeting();
  String get displayName => _auth.displayName;
  String? get avatarUrl => _auth.avatarUrl;

  List<TransactionModel> get thisMonth {
    final now = DateTime.now();
    return _txRepo.transactions
        .where((t) =>
            t.occurredAt.year == now.year && t.occurredAt.month == now.month)
        .toList();
  }

  double get income =>
      thisMonth.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);

  double get expense =>
      thisMonth.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);

  double get balance => income - expense;

  List<TransactionModel> get recent => _txRepo.transactions.take(5).toList();

  int get pendingCount => _txRepo.pendingCount;

  CategoryModel? categoryOf(String? id) => _catRepo.byId(id);

  Future<void> refreshData() => _sync.refreshAll();

  void openDetail(TransactionModel t) =>
      Get.toNamed(AppRoutes.transactionDetail, arguments: t.id);

  void addIncome() => Get.toNamed(AppRoutes.transactionForm, arguments: 'income');

  void addExpense() =>
      Get.toNamed(AppRoutes.transactionForm, arguments: 'expense');

  void seeAll() =>
      Get.find<ShellController>().changeTab(ShellController.transactionsTab);
}
