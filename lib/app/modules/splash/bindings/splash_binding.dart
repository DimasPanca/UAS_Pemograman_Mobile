import 'package:get/get.dart';

import '../controllers/splash_controller.dart';

class SplashBinding extends Bindings {
  @override
  void dependencies() {
    // put (bukan lazyPut) agar onReady langsung berjalan.
    Get.put(SplashController());
  }
}
