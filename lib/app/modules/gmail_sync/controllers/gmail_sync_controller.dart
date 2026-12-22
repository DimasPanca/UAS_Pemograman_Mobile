import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/services/bank_import_service.dart';
import '../../../data/services/budget_watcher.dart';
import '../../../data/services/gmail_service.dart';
import '../../../data/services/google_auth_service.dart';
import '../../../data/services/notification_service.dart';
import '../../../routes/app_routes.dart';

class GmailSyncController extends GetxController {
  final _gmail = Get.find<GmailService>();
  final _import = Get.find<BankImportService>();
  final _google = Get.find<GoogleAuthService>();
  final _catRepo = Get.find<CategoryRepository>();
  final _notifications = Get.find<NotificationService>();

  final isConnecting = false.obs;

  GmailService get gmail => _gmail;
  BankImportService get importer => _import;
  bool get isGoogleConfigured => _google.isConfigured;

  CategoryModel? categoryOf(String? id) => _catRepo.byId(id);

  Future<void> connect() async {
    if (isConnecting.value) return;
    isConnecting.value = true;
    try {
      final email = await _gmail.connect();
      AppSnackbar.success('Gmail $email terhubung.');
      await _notifications.requestPermission();
      await syncNow(interactive: false);
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isConnecting.value = false;
    }
  }

  Future<void> syncNow({bool interactive = true}) async {
    try {
      final result = await _import.run(interactive: interactive, notify: false);
      if (result.imported.isEmpty) {
        AppSnackbar.info('Semua transaksi BCA sudah tercatat.');
      } else {
        AppSnackbar.success(
          '${result.imported.length} transaksi baru dari email BCA.',
        );
        await Get.find<BudgetWatcher>().check();
      }
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    }
  }

  Future<void> confirmDisconnect() async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Putuskan Gmail?'),
        content: const Text(
          'Transaksi yang sudah tercatat tetap tersimpan. Impor otomatis akan berhenti sampai kamu menghubungkan Gmail lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Get.back(result: true),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _gmail.disconnect();
    await _google.disconnect();
    _import.lastResult.value = null;
    AppSnackbar.info('Gmail tidak lagi terhubung.');
  }

  void openTransaction(TransactionModel t) =>
      Get.toNamed(AppRoutes.transactionDetail, arguments: t.id);
}
