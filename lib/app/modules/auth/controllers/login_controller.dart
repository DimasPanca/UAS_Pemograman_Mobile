import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/services/auth_service.dart';
import '../../../routes/app_routes.dart';

class LoginController extends GetxController {
  final _auth = Get.find<AuthService>();

  final formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  final isLoading = false.obs;
  final isGoogleLoading = false.obs;

  bool get isBusy => isLoading.value || isGoogleLoading.value;

  Future<void> login() async {
    if (isBusy) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();

    isLoading.value = true;
    try {
      await _auth.signInWithEmail(
        emailController.text,
        passwordController.text,
      );
      Get.offAllNamed(AppRoutes.shell);
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loginWithGoogle() async {
    if (isBusy) return;
    isGoogleLoading.value = true;
    try {
      await _auth.signInWithGoogle();
      Get.offAllNamed(AppRoutes.shell);
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isGoogleLoading.value = false;
    }
  }

  void goToRegister() => Get.toNamed(AppRoutes.register);

  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
