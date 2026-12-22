import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../routes/app_routes.dart';

class TransactionDetailController extends GetxController {
  final _txRepo = Get.find<TransactionRepository>();
  final _catRepo = Get.find<CategoryRepository>();

  late final String transactionId = Get.arguments as String;
  final isDeleting = false.obs;

  /// Dibaca di dalam Obx sehingga ikut berubah setelah diedit.
  TransactionModel? get transaction {
    // Mengakses list Rx agar Obx mendeteksi perubahan.
    _txRepo.transactions.length;
    return _txRepo.byId(transactionId);
  }

  CategoryModel? categoryOf(String? id) => _catRepo.byId(id);

  void edit() =>
      Get.toNamed(AppRoutes.transactionForm, arguments: transactionId);

  Future<void> confirmDelete() async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: const Text('Transaksi yang dihapus tidak bisa dikembalikan.'),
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    isDeleting.value = true;
    try {
      final synced = await _txRepo.delete(transactionId);
      Get.back<void>();
      AppSnackbar.success(
        synced
            ? 'Transaksi dihapus.'
            : 'Transaksi dihapus dari perangkat. Server diperbarui saat online.',
      );
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isDeleting.value = false;
    }
  }
}
