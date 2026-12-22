import 'package:get/get.dart';

import '../../home/controllers/home_controller.dart';
import '../../profile/controllers/profile_controller.dart';
import '../../statistics/controllers/statistics_controller.dart';
import '../../transactions/controllers/transactions_controller.dart';
import '../controllers/shell_controller.dart';

class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ShellController());
    Get.lazyPut(() => HomeController());
    Get.lazyPut(() => TransactionsController());
    Get.lazyPut(() => StatisticsController());
    Get.lazyPut(() => ProfileController());
  }
}
