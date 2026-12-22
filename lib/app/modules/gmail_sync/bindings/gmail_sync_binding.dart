import 'package:get/get.dart';

import '../controllers/gmail_sync_controller.dart';

class GmailSyncBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => GmailSyncController());
  }
}
