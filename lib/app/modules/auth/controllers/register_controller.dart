import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/services/auth_service.dart';
import '../../../routes/app_routes.dart';

class RegisterController extends GetxController {
  final _auth = Get.find<AuthService>();

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();

  final isLoading = false.obs;

  Future<void> register() async {
    if (isLoading.value) return;
    if (!(formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();

    isLoading.value = true;
    try {
      final hasSession = await _auth.register(
        name: nameController.text,
        email: emailController.text,
        password: passwordController.text,
      );
      if (hasSession) {
        Get.offAllNamed(AppRoutes.shell);
        AppSnackbar.success('Akun berhasil dibuat. Selamat datang!');
      } else {
        await Get.defaultDialog<void>(
          title: 'Cek email kamu',
          middleText:
              'Kami sudah mengirim tautan konfirmasi ke ${emailController.text.trim()}. Buka tautan itu lalu masuk kembali.',
          textConfirm: 'Mengerti',
          onConfirm: Get.back,
          radius: 16,
        );
        Get.back<void>();
      }
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.onClose();
  }
}
