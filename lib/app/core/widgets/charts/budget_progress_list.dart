import 'package:flutter/material.dart';

import '../../../data/services/finance_analytics.dart';
import '../../theme/app_colors.dart';
import '../../utils/formatters.dart';

/// Daftar anggaran per kategori dengan warna status.
class BudgetProgressList extends StatelessWidget {
  const BudgetProgressList({super.key, required this.items, this.onTap});

  final List<BudgetStatus> items;
  final VoidCallback? onTap;

  Color _statusColor(BudgetStatus s) {
    if (s.isOver) return AppColors.expense;
    if (s.isWarning) return AppColors.warning;
    return AppColors.income;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final s in items)
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        s.category.iconData,
                        size: 18,
                        color: s.category.colorValue,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.category.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _statusColor(s).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${(s.ratio * 100).round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _statusColor(s),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: s.ratio.clamp(0.0, 1.0).toDouble(),
                      minHeight: 10,
                      color: _statusColor(s),
                      backgroundColor: _statusColor(s).withValues(alpha: 0.12),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.isOver
                        ? 'Lewat ${Fmt.currency(-s.remaining)} dari batas ${Fmt.currency(s.limit)}'
                        : 'Terpakai ${Fmt.currency(s.spent)} dari ${Fmt.currency(s.limit)}, sisa ${Fmt.currency(s.remaining)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
