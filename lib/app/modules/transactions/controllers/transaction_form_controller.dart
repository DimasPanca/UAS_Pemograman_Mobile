import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_exception.dart';
import '../../../core/utils/input_formatters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/transaction_model.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/services/auto_categorizer.dart';

/// Form tambah dan ubah transaksi.
/// Argumen route: id transaksi (String) untuk mode ubah, atau
/// 'income' / 'expense' untuk mode tambah dengan jenis tertentu.
class TransactionFormController extends GetxController {
  final _txRepo = Get.find<TransactionRepository>();
  final _catRepo = Get.find<CategoryRepository>();

  final formKey = GlobalKey<FormState>();
  final amountController = TextEditingController();
  final titleController = TextEditingController();
  final merchantController = TextEditingController();
  final noteController = TextEditingController();

  final type = 'expense'.obs;
  final selectedCategoryId = RxnString();
  final occurredAt = DateTime.now().obs;
  final channel = TxChannel.manual.obs;
  final isSaving = false.obs;
  final categoryError = RxnString();

  TransactionModel? _editing;

  bool get isEdit => _editing != null;
  TransactionModel? get editing => _editing;

  List<CategoryModel> get categories => _catRepo.byType(type.value);

  @override
  void onInit() {
    super.onInit();
    final arg = Get.arguments;
    if (arg is String && (arg == 'income' || arg == 'expense')) {
      type.value = arg;
    } else if (arg is String) {
      _editing = _txRepo.byId(arg);
    }
    final t = _editing;
    if (t != null) {
      type.value = t.type;
      amountController.text = ThousandsFormatter.format(t.amount);
      titleController.text = t.title;
      merchantController.text = t.merchant ?? '';
      noteController.text = t.note ?? '';
      selectedCategoryId.value = t.categoryId;
      occurredAt.value = t.occurredAt;
      channel.value = t.channel;
    }
  }

  void setType(String value) {
    if (type.value == value) return;
    type.value = value;
    final current = _catRepo.byId(selectedCategoryId.value);
    if (current != null && current.type != value) {
      selectedCategoryId.value = null;
    }
  }

  void selectCategory(CategoryModel category) {
    selectedCategoryId.value = category.id;
    categoryError.value = null;
    // Isi judul otomatis jika masih kosong.
    if (titleController.text.trim().isEmpty) {
      titleController.text = category.name;
    }
  }

  void setChannel(String value) => channel.value = value;

  Future<void> pickDateTime(BuildContext context) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: occurredAt.value,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Pilih tanggal transaksi',
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(occurredAt.value),
      helpText: 'Pilih jam transaksi',
    );
    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? occurredAt.value.hour,
      time?.minute ?? occurredAt.value.minute,
    );
    occurredAt.value = picked.isAfter(now) ? now : picked;
  }

  Future<void> save() async {
    if (isSaving.value) return;
    final formValid = formKey.currentState?.validate() ?? false;
    if (selectedCategoryId.value == null) {
      categoryError.value = 'Pilih salah satu kategori';
    }
    if (!formValid || selectedCategoryId.value == null) return;
    FocusManager.instance.primaryFocus?.unfocus();

    String? clean(String text) => text.trim().isEmpty ? null : text.trim();

    final base = _editing;
    final item = TransactionModel(
      id: base?.id ?? _txRepo.newId(),
      userId: base?.userId ?? '',
      categoryId: selectedCategoryId.value,
      type: type.value,
      amount: ThousandsFormatter.parse(amountController.text),
      title: titleController.text.trim(),
      merchant: clean(merchantController.text),
      note: clean(noteController.text),
      channel: channel.value,
      source: base?.source ?? 'manual',
      referenceNo: base?.referenceNo,
      occurredAt: occurredAt.value,
    );

    isSaving.value = true;
    try {
      final synced = await _txRepo.save(item);
      // Pelajari koreksi kategori untuk transaksi hasil impor email.
      if (base != null &&
          base.isFromGmail &&
          base.categoryId != item.categoryId &&
          item.categoryId != null) {
        await AutoCategorizer().learn(item.merchant, item.categoryId!);
      }
      Get.back<bool>(result: true);
      if (synced) {
        AppSnackbar.success(
          isEdit ? 'Perubahan disimpan.' : 'Transaksi berhasil dicatat.',
        );
      } else {
        AppSnackbar.info(
          'Tersimpan di perangkat. Akan disinkronkan saat online.',
          title: 'Mode offline',
        );
      }
    } catch (e) {
      AppSnackbar.error(ErrorMapper.message(e));
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    amountController.dispose();
    titleController.dispose();
    merchantController.dispose();
    noteController.dispose();
    super.onClose();
  }
}
