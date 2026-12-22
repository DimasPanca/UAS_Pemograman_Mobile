import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/category_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/input_formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/category_model.dart';

/// Data yang dikembalikan form kategori ke controller.
class CategoryFormResult {
  const CategoryFormResult({
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    this.monthlyLimit,
  });

  final String name;
  final String type;
  final String icon;
  final String color;

  /// Batas belanja per bulan, null jika tidak dibatasi.
  final double? monthlyLimit;
}

/// Bottom sheet untuk tambah atau ubah kategori.
/// State di sini hanya state tampilan (pilihan ikon dan warna);
/// penyimpanan tetap dilakukan oleh CategoriesController.
class CategoryFormSheet extends StatefulWidget {
  const CategoryFormSheet({super.key, this.initial, required this.type});

  final CategoryModel? initial;
  final String type;

  @override
  State<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController =
      TextEditingController(text: widget.initial?.name ?? '');
  late final _limitController = TextEditingController(
    text: widget.initial?.monthlyLimit == null
        ? ''
        : ThousandsFormatter.format(widget.initial!.monthlyLimit!),
  );
  late String _icon = widget.initial?.icon ?? 'category';
  late String _color = widget.initial?.color ?? CategoryIcons.colors.first;

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Get.back(
      result: CategoryFormResult(
        name: _nameController.text.trim(),
        type: widget.type,
        icon: _icon,
        color: _color,
        monthlyLimit: _parseLimit(),
      ),
    );
  }

  double? _parseLimit() {
    final value = ThousandsFormatter.parse(_limitController.text);
    return value <= 0 ? null : value;
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.fromHex(_color);
    final isEdit = widget.initial != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).dividerColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(CategoryIcons.of(_icon), color: color),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        isEdit ? 'Ubah kategori' : 'Kategori baru',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Chip(
                      label: Text(
                        widget.type == 'income' ? 'Pemasukan' : 'Pengeluaran',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 40,
                  decoration: const InputDecoration(
                    labelText: 'Nama kategori',
                    hintText: 'Contoh: Kopi',
                  ),
                  validator: (v) => Validators.required(v, field: 'Nama'),
                ),
                if (widget.type == 'expense') ...[
                  TextFormField(
                    controller: _limitController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [ThousandsFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Anggaran per bulan (opsional)',
                      hintText: 'Kosongkan jika tanpa batas',
                      prefixText: 'Rp ',
                      prefixIcon: Icon(Icons.savings_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const SizedBox(height: 8),
                const Text(
                  'Ikon',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final entry in CategoryIcons.all.entries)
                      InkWell(
                        onTap: () => setState(() => _icon = entry.key),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _icon == entry.key
                                ? color
                                : color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            entry.value,
                            size: 22,
                            color: _icon == entry.key ? Colors.white : color,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Warna',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final hex in CategoryIcons.colors)
                      GestureDetector(
                        onTap: () => setState(() => _color = hex),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.fromHex(hex),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == hex
                                  ? Theme.of(context).colorScheme.onSurface
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                          child: _color == hex
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _submit,
                  child: Text(isEdit ? 'Simpan perubahan' : 'Tambah kategori'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
