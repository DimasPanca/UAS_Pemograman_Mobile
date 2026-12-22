import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';

/// Notifikasi singkat di bagian bawah layar.
class AppSnackbar {
  AppSnackbar._();

  static void success(String message, {String title = 'Berhasil'}) =>
      _show(title, message, AppColors.income, Icons.check_circle_rounded);

  static void error(String message, {String title = 'Gagal'}) =>
      _show(title, message, AppColors.expense, Icons.error_rounded);

  static void info(String message, {String title = 'Info'}) =>
      _show(title, message, AppColors.primary, Icons.info_rounded);

  static void _show(String title, String message, Color color, IconData icon) {
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: color,
      colorText: Colors.white,
      icon: Icon(icon, color: Colors.white),
      margin: const EdgeInsets.all(16),
      borderRadius: 14,
      duration: const Duration(seconds: 3),
      shouldIconPulse: false,
    );
  }
}
