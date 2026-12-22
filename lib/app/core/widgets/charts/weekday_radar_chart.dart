import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

/// Pola pengeluaran per hari dalam seminggu.
class WeekdayRadarChart extends StatelessWidget {
  const WeekdayRadarChart({super.key, required this.values});

  /// 7 nilai, indeks 0 = Senin.
  final List<double> values;

  static const _labels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    const color = AppColors.violet;
    final grid = Theme.of(context).dividerColor;

    return SizedBox(
      height: 230,
      child: RadarChart(
        RadarChartData(
          radarShape: RadarShape.polygon,
          radarBackgroundColor: Colors.transparent,
          borderData: FlBorderData(show: false),
          radarBorderData: BorderSide(color: grid, width: 1.2),
          gridBorderData: BorderSide(color: grid, width: 1),
          tickBorderData: const BorderSide(color: Colors.transparent),
          tickCount: 3,
          ticksTextStyle:
              const TextStyle(color: Colors.transparent, fontSize: 1),
          titlePositionPercentageOffset: 0.12,
          titleTextStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
          getTitle: (index, angle) => RadarChartTitle(text: _labels[index]),
          dataSets: [
            RadarDataSet(
              fillColor: color.withValues(alpha: 0.25),
              borderColor: color,
              borderWidth: 2.2,
              entryRadius: 3,
              dataEntries: [for (final v in values) RadarEntry(value: v)],
            ),
          ],
        ),
      ),
    );
  }
}
