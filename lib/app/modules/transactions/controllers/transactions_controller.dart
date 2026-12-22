import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/csv_export_service.dart';
import '../../../data/services/sync_service.dart';
import '../../../routes/app_routes.dart';

class DaySection {
  const DaySection(this.day, this.items);

  final DateTime day;
  final List<TransactionModel> items;

  double get total => items.fold<double>(0, (sum, t) => sum + t.signedAmount);
}

/// Halaman daftar transaksi: filter bulan, jenis, dan pencarian.
class TransactionsController extends GetxController {
  final _txRepo = Get.find<TransactionRepository>();
  final _catRepo = Get.find<CategoryRepository>();
  final _sync = Get.find<SyncService>();
  final _csv = CsvExportService();

  final searchController = TextEditingController();
  final query = ''.obs;

  /// null = semua, 'income', atau 'expense'
  final typeFilter = RxnString();
  final month = DateTime(DateTime.now().year, DateTime.now().month).obs;
  final isExporting = false.obs;

  SyncService get sync => _sync;

  CategoryModel? categoryOf(String? id) => _catRepo.byId(id);

  bool get isCurrentMonth {
    final now = DateTime.now();
    return month.value.year == now.year && month.value.month == now.month;
  }

  List<TransactionModel> get monthItems {
    final m = month.value;
    return _txRepo.transactions
        .where((t) =>
            t.occurredAt.year == m.year && t.occurredAt.month == m.month)
        .toList();
  }

  List<TransactionModel> get filtered {
    final q = query.value.trim().toLowerCase();
    final type = typeFilter.value;
    return monthItems.where((t) {
      if (type != null && t.type != type) return false;
      if (q.isEmpty) return true;
      final category = categoryOf(t.categoryId)?.name ?? '';
      return t.title.toLowerCase().contains(q) ||
          (t.merchant ?? '').toLowerCase().contains(q) ||
          (t.note ?? '').toLowerCase().contains(q) ||
          category.toLowerCase().contains(q);
    }).toList();
  }

  List<DaySection> get sections {
    final map = <DateTime, List<TransactionModel>>{};
    for (final t in filtered) {
      final day = DateTime(t.occurredAt.year, t.occurredAt.month, t.occurredAt.day);
      map.putIfAbsent(day, () => []).add(t);
    }
    final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return days.map((d) => DaySection(d, map[d]!)).toList();
  }

  double get monthIncome => monthItems
      .where((t) => t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get monthExpense => monthItems
      .where((t) => !t.isIncome)
      .fold(0.0, (sum, t) => sum + t.amount);

  void previousMonth() {
    final m = month.value;
    month.value = DateTime(m.year, m.month - 1);
  }

  void nextMonth() {
    if (isCurrentMonth) return;
    final m = month.value;
    month.value = DateTime(m.year, m.month + 1);
  }

  void setType(String? type) => typeFilter.value = type;

  void onSearchChanged(String value) => query.value = value;

  void clearSearch() {
    searchController.clear();
    query.value = '';
  }

  Future<void> refreshData() async {
    final ok = await _sync.refreshAll();
    if (!ok && _sync.lastError.value != null) {
      AppSnackbar.error(_sync.lastError.value!);
    }
  }

  void openDetail(TransactionModel t) =>
      Get.toNamed(AppRoutes.transactionDetail, arguments: t.id);

  void openCreate() => Get.toNamed(AppRoutes.transactionForm);

  Future<void> exportCsv() async {
    final items = filtered;
    if (items.isEmpty) {
      AppSnackbar.info('Tidak ada transaksi untuk diekspor pada filter ini.');
      return;
    }
    isExporting.value = true;
    try {
      final csv = _csv.buildCsv(items, categoryOf);
      final file = await _csv.writeFile(csv);
      await _csv.share(file);
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isExporting.value = false;
    }
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }
}
