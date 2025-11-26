import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';

import 'chart_empty_view.dart';

class SalesExpenseLineChart extends StatelessWidget {
  const SalesExpenseLineChart({
    super.key,
    required this.points,
    this.height = 320,
    this.onPointSelected,
  });

  final List<SalesExpenseTrendPoint> points;
  final double height;
  final ValueChanged<SalesExpenseTrendPoint?>? onPointSelected;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return const ChartEmptyView(
        message: 'No sales or expenses recorded for this range.',
      );
    }

    final theme = Theme.of(context);
    final salesColor = theme.colorScheme.primary;
    final expenseColor = theme.colorScheme.error;
    var maxValue = 0.0;
    for (final point in points) {
      maxValue = math.max(
        maxValue,
        math.max(point.totalSales, point.totalExpenses),
      );
    }
    final maxY = maxValue <= 0 ? 100.0 : maxValue * 1.15;
    final labels = _buildLabels(points);

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: math.max(maxY / 4, 1),
            getDrawingHorizontalLine: (value) => FlLine(
              color: theme.colorScheme.outlineVariant.withOpacity(0.3),
              strokeWidth: 0.8,
            ),
          ),
          borderData: FlBorderData(
            show: true,
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withOpacity(0.5),
              width: 1,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) {
                  final index = value.round();
                  if (index < 0 || index >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 8,
                    child: Text(
                      labels[index],
                      style: theme.textTheme.bodySmall,
                    ),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                getTitlesWidget: (value, meta) => SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    value.toStringAsFixed(0),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            enabled: true,
            touchCallback: (event, response) {
              final shouldClear =
                  !event.isInterestedForInteractions ||
                  response == null ||
                  response.lineBarSpots == null ||
                  response.lineBarSpots!.isEmpty;
              if (shouldClear) {
                onPointSelected?.call(null);
                return;
              }
              final spot = response.lineBarSpots!.first;
              final index = spot.x.toInt();
              if (index >= 0 && index < points.length) {
                onPointSelected?.call(points[index]);
              }
            },
            touchTooltipData: LineTouchTooltipData(
              tooltipBgColor: theme.colorScheme.surfaceContainerHighest,
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final index = spot.x.toInt();
                  final point = points[index];
                  final isSalesSeries = spot.bar.color == salesColor;
                  final value = isSalesSeries
                      ? point.totalSales
                      : point.totalExpenses;
                  final label = isSalesSeries ? 'Sales' : 'Expenses';
                  return LineTooltipItem(
                    '$label: ${value.toStringAsFixed(2)}',
                    theme.textTheme.bodyMedium!,
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: _buildSpots((point) => point.totalSales),
              isCurved: true,
              color: salesColor,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: salesColor.withOpacity(0.15),
              ),
            ),
            LineChartBarData(
              spots: _buildSpots((point) => point.totalExpenses),
              isCurved: true,
              color: expenseColor,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: expenseColor.withOpacity(0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<FlSpot> _buildSpots(
    double Function(SalesExpenseTrendPoint point) selector,
  ) {
    return List<FlSpot>.generate(
      points.length,
      (index) => FlSpot(index.toDouble(), selector(points[index])),
    );
  }

  List<String> _buildLabels(List<SalesExpenseTrendPoint> values) {
    if (values.length <= 8) {
      return values.map(_formatLabel).toList();
    }
    final interval = (values.length / 8).ceil();
    return List<String>.generate(values.length, (index) {
      final showLabel = index % interval == 0 || index == values.length - 1;
      return showLabel ? _formatLabel(values[index]) : '';
    });
  }

  String _formatLabel(SalesExpenseTrendPoint point) {
    final date = point.date;
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month';
  }
}
