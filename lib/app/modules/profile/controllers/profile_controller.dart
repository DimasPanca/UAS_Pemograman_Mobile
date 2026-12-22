import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/gmail_service.dart';
import '../../../data/services/notification_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_routes.dart';

class ProfileController extends GetxController {
  final _auth = Get.find<AuthService>();
  final _storage = Get.find<StorageService>();
  final _sync = Get.find<SyncService>();
  final _gmail = Get.find<GmailService>();
  final _notifications = Get.find<NotificationService>();

  late final themeMode = _storage.themeMode.obs;
  final isSigningOut = false.obs;

  AuthService get auth => _auth;
  GmailService get gmail => _gmail;
  RxBool get reminderEnabled => _notifications.reminderEnabled;

  void openCategories() => Get.toNamed(AppRoutes.categories);

  void openGmailSync() => Get.toNamed(AppRoutes.gmailSync);

  Future<void> toggleReminder(bool enabled) async {
    try {
      await _notifications.setDailyReminder(enabled);
      if (enabled && !_notifications.reminderEnabled.value) {
        AppSnackbar.error('Izin notifikasi ditolak. Aktifkan dari pengaturan HP.');
      } else if (enabled) {
        AppSnackbar.success('Pengingat harian aktif.');
      }
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    }
  }

  Future<void> changeTheme(ThemeMode mode) async {
    themeMode.value = mode;
    Get.changeThemeMode(mode);
    await _storage.saveThemeMode(mode);
  }

  Future<void> editName() async {
    final textController = TextEditingController(text: _auth.displayName);
    final formKey = GlobalKey<FormState>();
    final newName = await Get.dialog<String>(
      AlertDialog(
        title: const Text('Ubah nama'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: textController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            validator: Validators.name,
            decoration: const InputDecoration(hintText: 'Nama lengkap'),
          ),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Get.back(result: textController.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    // Dispose setelah animasi dialog selesai agar tidak error.
    Future<void>.delayed(
      const Duration(milliseconds: 500),
      textController.dispose,
    );
    if (newName == null || newName == _auth.displayName) return;

    try {
      await _auth.updateName(newName);
      AppSnackbar.success('Nama berhasil diperbarui.');
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    }
  }

  Future<void> confirmLogout() async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Kamu perlu masuk lagi untuk melihat catatan keuangan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 44),
              backgroundColor: Theme.of(Get.context!).colorScheme.error,
            ),
            onPressed: () => Get.back(result: true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (ok == true) await logout();
  }

  Future<void> logout() async {
    isSigningOut.value = true;
    try {
      // Gmail diputus lebih dulu agar impor yang sedang berjalan berhenti.
      await _gmail.disconnect();
      await _auth.signOut();
      await _sync.clearLocalData();
      if (_notifications.reminderEnabled.value) {
        await _notifications.setDailyReminder(false);
      }
      Get.offAllNamed(AppRoutes.login);
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isSigningOut.value = false;
    }
  }
}
