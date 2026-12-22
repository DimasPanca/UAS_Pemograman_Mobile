import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/auth_service.dart';
import '../views/category_form_sheet.dart';

class CategoriesController extends GetxController {
  final _repo = Get.find<CategoryRepository>();
  final _txRepo = Get.find<TransactionRepository>();
  final _auth = Get.find<AuthService>();

  /// Tab aktif: 'expense' atau 'income'
  final type = 'expense'.obs;
  final isSaving = false.obs;

  List<CategoryModel> get items => _repo.byType(type.value);

  int usageCount(String categoryId) =>
      _txRepo.transactions.where((t) => t.categoryId == categoryId).length;

  void setType(String value) => type.value = value;

  Future<void> openForm([CategoryModel? category]) async {
    final result = await Get.bottomSheet<CategoryFormResult>(
      CategoryFormSheet(initial: category, type: category?.type ?? type.value),
      isScrollControlled: true,
      backgroundColor: Theme.of(Get.context!).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    );
    if (result == null) return;
    await _save(category, result);
  }

  Future<void> _save(CategoryModel? existing, CategoryFormResult form) async {
    final duplicate = _repo.byName(form.name, form.type);
    if (duplicate != null && duplicate.id != existing?.id) {
      AppSnackbar.error('Kategori "${form.name}" sudah ada.');
      return;
    }

    final item = existing?.copyWith(
          name: form.name,
          icon: form.icon,
          color: form.color,
          monthlyLimit: form.monthlyLimit,
          clearLimit: form.monthlyLimit == null,
        ) ??
        CategoryModel(
          id: _repo.newId(),
          userId: _auth.userId,
          name: form.name,
          type: form.type,
          icon: form.icon,
          color: form.color,
          monthlyLimit: form.monthlyLimit,
        );

    isSaving.value = true;
    try {
      await _repo.save(item);
      AppSnackbar.success(
        existing == null ? 'Kategori ditambahkan.' : 'Kategori diperbarui.',
      );
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> confirmDelete(CategoryModel category) async {
    final used = usageCount(category.id);
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Hapus "${category.name}"?'),
        content: Text(
          used == 0
              ? 'Kategori ini belum dipakai transaksi apa pun.'
              : '$used transaksi akan menjadi "Tanpa kategori".',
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await _repo.delete(category.id);
      AppSnackbar.success('Kategori dihapus.');
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    }
  }
}
