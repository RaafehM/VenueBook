import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:venuebook/domain/entities/dashboard_metrics.dart';

import 'chart_empty_view.dart';

class ProfitByLocationBarChart extends StatefulWidget {
  const ProfitByLocationBarChart({
    super.key,
    required this.entries,
    this.height = 320,
    this.onBarSelected,
  });

  final List<LocationProfitChartEntry> entries;
  final double height;
  final ValueChanged<LocationProfitChartEntry?>? onBarSelected;

  @override
  State<ProfitByLocationBarChart> createState() =>
      _ProfitByLocationBarChartState();
}

class _ProfitByLocationBarChartState extends State<ProfitByLocationBarChart> {
  late List<LocationProfitChartEntry> _entries;
  late double _maxY;
  late double _minY;

  @override
  void initState() {
    super.initState();
    _recomputeMetrics();
  }

  @override
  void didUpdateWidget(covariant ProfitByLocationBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.entries, widget.entries)) {
      _recomputeMetrics();
    }
  }

  void _recomputeMetrics() {
    _entries = List<LocationProfitChartEntry>.unmodifiable(widget.entries);
    if (_entries.isEmpty) {
      _maxY = 100;
      _minY = 0;
      return;
    }

    var maxValue = _entries.first.netProfit;
    var minValue = _entries.first.netProfit;
    for (final entry in _entries.skip(1)) {
      maxValue = math.max(maxValue, entry.netProfit);
      minValue = math.min(minValue, entry.netProfit);
    }
    _maxY = maxValue <= 0 ? 100.0 : maxValue * 1.15;
    _minY = minValue >= 0 ? 0.0 : minValue * 1.1;
  }

  @override
  Widget build(BuildContext context) {
    if (_entries.isEmpty) {
      return const ChartEmptyView(
        message: 'No location data available for this range.',
      );
    }
    final theme = Theme.of(context);

    return SizedBox(
      height: widget.height,
      child: RepaintBoundary(
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            minY: _minY,
            maxY: _maxY,
            barGroups: _buildGroups(theme),
            gridData: FlGridData(
              show: true,
              drawHorizontalLine: true,
              horizontalInterval: math.max((_maxY - _minY).abs() / 4, 1),
              getDrawingHorizontalLine: (value) => FlLine(
                color: theme.colorScheme.outlineVariant.withOpacity(0.3),
                strokeWidth: 0.8,
              ),
            ),
            borderData: FlBorderData(
              show: true,
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withOpacity(0.5),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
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
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 48,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= _entries.length) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      axisSide: meta.axisSide,
                      space: 12,
                      child: Text(
                        _abbreviate(_entries[index].locationName),
                        style: theme.textTheme.bodySmall,
                      ),
                    );
                  },
                ),
              ),
            ),
            barTouchData: BarTouchData(
              enabled: true,
              touchCallback: (event, response) {
                if (!event.isInterestedForInteractions ||
                    response?.spot == null) {
                  widget.onBarSelected?.call(null);
                  return;
                }
                final index = response!.spot!.touchedBarGroupIndex;
                if (index >= 0 && index < _entries.length) {
                  widget.onBarSelected?.call(_entries[index]);
                }
              },
              touchTooltipData: BarTouchTooltipData(
                tooltipBgColor: theme.colorScheme.surfaceContainerHighest,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final entry = _entries[groupIndex];
                  final value = entry.netProfit;
                  return BarTooltipItem(
                    '${entry.locationName}\n${value.toStringAsFixed(2)}',
                    theme.textTheme.bodyMedium!,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _abbreviate(String name) {
    if (name.length <= 10) {
      return name;
    }
    return '${name.substring(0, 9)}…';
  }

  List<BarChartGroupData> _buildGroups(ThemeData theme) {
    return List<BarChartGroupData>.generate(_entries.length, (index) {
      final entry = _entries[index];
      final positive = entry.netProfit >= 0;
      final color = positive
          ? theme.colorScheme.primary
          : theme.colorScheme.error;
      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: entry.netProfit,
            color: color,
            width: 18,
            borderRadius: positive
                ? const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(6),
                  )
                : const BorderRadius.only(
                    bottomLeft: Radius.circular(6),
                    bottomRight: Radius.circular(6),
                  ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 0,
              color: theme.colorScheme.secondary.withOpacity(0.15),
            ),
          ),
        ],
      );
    });
  }
}
