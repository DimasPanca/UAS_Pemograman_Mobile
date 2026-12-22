import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/state_views.dart';
import '../controllers/categories_controller.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kategori dan anggaran')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: controller.openForm,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Kategori'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: Obx(
              () => SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Pengeluaran'),
                      icon: Icon(Icons.north_east_rounded),
                    ),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Pemasukan'),
                      icon: Icon(Icons.south_west_rounded),
                    ),
                  ],
                  selected: {controller.type.value},
                  onSelectionChanged: (v) => controller.setType(v.first),
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              final items = controller.items;
              if (items.isEmpty) {
                return EmptyState(
                  icon: Icons.category_rounded,
                  title: 'Belum ada kategori',
                  message: 'Tambahkan kategori untuk mengelompokkan transaksi.',
                  actionLabel: 'Tambah kategori',
                  onAction: controller.openForm,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
                itemCount: items.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final c = items[index];
                  final used = controller.usageCount(c.id);
                  return Card(
                    child: ListTile(
                      onTap: () => controller.openForm(c),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c.colorValue.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(c.iconData, color: c.colorValue),
                      ),
                      title: Text(
                        c.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        c.hasLimit
                            ? '$used transaksi • Anggaran ${Fmt.currency(c.monthlyLimit!)}/bln'
                            : '$used transaksi',
                      ),
                      trailing: IconButton(
                        tooltip: 'Hapus',
                        onPressed: () => controller.confirmDelete(c),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
