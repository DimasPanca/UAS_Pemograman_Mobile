import 'package:get/get.dart';

import '../../../data/services/auth_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../routes/app_routes.dart';

class SplashController extends GetxController {
  final _storage = Get.find<StorageService>();
  final _auth = Get.find<AuthService>();

  @override
  void onReady() {
    super.onReady();
    _decideRoute();
  }

  Future<void> _decideRoute() async {
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    if (!_storage.onboardingSeen) {
      Get.offAllNamed(AppRoutes.onboarding);
    } else if (_auth.isLoggedIn) {
      Get.offAllNamed(AppRoutes.shell);
    } else {
      Get.offAllNamed(AppRoutes.login);
    }
  }
}
