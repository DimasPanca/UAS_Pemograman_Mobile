import 'package:get/get.dart';

import '../controllers/transaction_detail_controller.dart';
import '../controllers/transaction_form_controller.dart';

class TransactionFormBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TransactionFormController());
  }
}

class TransactionDetailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => TransactionDetailController());
  }
}
