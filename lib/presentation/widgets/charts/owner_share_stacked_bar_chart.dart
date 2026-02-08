import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:venuebook/presentation/screens/profit_analysis/profit_analysis_controller.dart';

import 'chart_empty_view.dart';

const _palette = [
  Color(0xFF1E88E5),
  Color(0xFFD81B60),
  Color(0xFF43A047),
  Color(0xFFFB8C00),
  Color(0xFF8E24AA),
  Color(0xFF00ACC1),
  Color(0xFF6D4C41),
  Color(0xFF3949AB),
  Color(0xFF7CB342),
  Color(0xFFFF7043),
];

class OwnerShareStackedBarChart extends StatefulWidget {
  const OwnerShareStackedBarChart({
    super.key,
    required this.entries,
    this.height = 360,
  });

  final List<OwnerShareStackedBarEntry> entries;
  final double height;

  @override
  State<OwnerShareStackedBarChart> createState() =>
      _OwnerShareStackedBarChartState();
}

class _OwnerShareStackedBarChartState extends State<OwnerShareStackedBarChart> {
  late List<OwnerShareStackedBarEntry> _entries;
  late _ChartExtremes _extremes;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  @override
  void didUpdateWidget(covariant OwnerShareStackedBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.entries, widget.entries)) {
      _recompute();
    }
  }

  void _recompute() {
    _entries = List<OwnerShareStackedBarEntry>.unmodifiable(widget.entries);
    _extremes = _calculateExtremes(_entries);
  }

  @override
  Widget build(BuildContext context) {
    if (_entries.isEmpty) {
      return const ChartEmptyView(
        message: 'No ownership distribution data for this range.',
      );
    }

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: widget.height,
          child: RepaintBoundary(
            child: BarChart(
              BarChartData(
                minY: _extremes.min,
                maxY: _extremes.max,
                barGroups: _buildGroups(),
                alignment: BarChartAlignment.spaceAround,
                gridData: FlGridData(
                  show: true,
                  drawHorizontalLine: true,
                  horizontalInterval: math.max(
                    (_extremes.max - _extremes.min).abs() / 4,
                    1,
                  ),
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
                      reservedSize: 56,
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
                      reservedSize: 56,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= _entries.length) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 14,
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
                  touchTooltipData: BarTouchTooltipData(
                    tooltipRoundedRadius: 6,
                    tooltipPadding: const EdgeInsets.all(12),
                    tooltipBgColor: theme.colorScheme.surfaceContainerHighest,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      if (groupIndex < 0 || groupIndex >= _entries.length) {
                        return null;
                      }
                      final entry = _entries[groupIndex];
                      final buffer = StringBuffer()
                        ..writeln(entry.locationName);
                      for (final segment in entry.segments) {
                        buffer.writeln(
                          '${segment.ownerName}: ${segment.amount.toStringAsFixed(2)}',
                        );
                      }
                      return BarTooltipItem(
                        buffer.toString(),
                        theme.textTheme.bodyMedium!,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _Legend(entries: _entries),
      ],
    );
  }

  List<BarChartGroupData> _buildGroups() {
    return List<BarChartGroupData>.generate(_entries.length, (index) {
      final entry = _entries[index];
      return BarChartGroupData(x: index, barRods: [_buildRod(entry)]);
    });
  }

  BarChartRodData _buildRod(OwnerShareStackedBarEntry entry) {
    var positiveBase = 0.0;
    var negativeBase = 0.0;
    final stackItems = <BarChartRodStackItem>[];

    if (entry.segments.isEmpty) {
      stackItems.add(BarChartRodStackItem(0, 0, Colors.grey));
    } else {
      for (final segment in entry.segments) {
        final color = _colorForOwner(segment.ownerName);
        if (segment.amount >= 0) {
          final from = positiveBase;
          final to = positiveBase + segment.amount;
          stackItems.add(BarChartRodStackItem(from, to, color));
          positiveBase = to;
        } else {
          final from = negativeBase + segment.amount;
          final to = negativeBase;
          stackItems.add(BarChartRodStackItem(from, to, color));
          negativeBase = from;
        }
      }
    }

    return BarChartRodData(
      fromY: negativeBase,
      toY: positiveBase,
      rodStackItems: stackItems,
      width: 24,
      borderRadius: BorderRadius.zero,
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.entries});

  final List<OwnerShareStackedBarEntry> entries;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totals = <String, double>{};
    for (final entry in entries) {
      for (final segment in entry.segments) {
        totals.update(
          segment.ownerName,
          (value) => value + segment.amount,
          ifAbsent: () => segment.amount,
        );
      }
    }
    final rows = totals.entries.toList()
      ..sort((a, b) => b.value.abs().compareTo(a.value.abs()));

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: rows.map((entry) {
        final color = _colorForOwner(entry.key);
        return SizedBox(
          width: 220,
          child: Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      entry.value.toStringAsFixed(2),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.textTheme.bodySmall?.color?.withOpacity(
                          0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

_ChartExtremes _calculateExtremes(List<OwnerShareStackedBarEntry> entries) {
  var maxY = 0.0;
  var minY = 0.0;
  for (final entry in entries) {
    var positive = 0.0;
    var negative = 0.0;
    for (final segment in entry.segments) {
      if (segment.amount >= 0) {
        positive += segment.amount;
      } else {
        negative += segment.amount;
      }
    }
    maxY = math.max(maxY, positive);
    minY = math.min(minY, negative);
  }

  if (maxY == 0 && minY == 0) {
    return const _ChartExtremes(min: -100, max: 100);
  }
  final padding = (maxY - minY).abs() * 0.1;
  final adjustedMax = math.max(0.0, maxY + padding);
  final adjustedMin = math.min(0.0, minY - padding);
  return _ChartExtremes(min: adjustedMin, max: adjustedMax);
}

Color _colorForOwner(String ownerName) {
  final index = ownerName.hashCode.abs() % _palette.length;
  return _palette[index];
}

String _abbreviate(String value) {
  if (value.length <= 12) {
    return value;
  }
  return '${value.substring(0, 11)}…';
}

class _ChartExtremes {
  const _ChartExtremes({required this.min, required this.max});

  final double min;
  final double max;
}
