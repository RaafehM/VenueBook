import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';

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
];

class ExpenseBreakdownPieChart extends StatelessWidget {
  const ExpenseBreakdownPieChart({
    super.key,
    required this.slices,
    this.onSliceSelected,
  });

  final List<CategoryBreakdownSlice> slices;
  final ValueChanged<CategoryBreakdownSlice?>? onSliceSelected;

  @override
  Widget build(BuildContext context) {
    return _CategoryBreakdownPieChart(
      slices: slices,
      emptyMessage: 'No expense data available for this range.',
      onSliceSelected: onSliceSelected,
    );
  }
}

class SalesBreakdownPieChart extends StatelessWidget {
  const SalesBreakdownPieChart({
    super.key,
    required this.slices,
    this.onSliceSelected,
  });

  final List<CategoryBreakdownSlice> slices;
  final ValueChanged<CategoryBreakdownSlice?>? onSliceSelected;

  @override
  Widget build(BuildContext context) {
    return _CategoryBreakdownPieChart(
      slices: slices,
      emptyMessage: 'No sales category data available for this range.',
      onSliceSelected: onSliceSelected,
    );
  }
}

class _CategoryBreakdownPieChart extends StatefulWidget {
  const _CategoryBreakdownPieChart({
    required this.slices,
    required this.emptyMessage,
    this.onSliceSelected,
  });

  final List<CategoryBreakdownSlice> slices;
  final String emptyMessage;
  final ValueChanged<CategoryBreakdownSlice?>? onSliceSelected;

  @override
  State<_CategoryBreakdownPieChart> createState() =>
      _CategoryBreakdownPieChartState();
}

class _CategoryBreakdownPieChartState
    extends State<_CategoryBreakdownPieChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.slices.isEmpty) {
      return ChartEmptyView(message: widget.emptyMessage);
    }
    final total = widget.slices.fold<double>(
      0,
      (sum, slice) => sum + slice.amount,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final chartSize = math.min(constraints.maxWidth, 360.0);
        return Column(
          children: [
            SizedBox(
              height: chartSize,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: chartSize * 0.2,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response?.touchedSection == null) {
                        setState(() => _touchedIndex = null);
                        widget.onSliceSelected?.call(null);
                        return;
                      }
                      final index =
                          response!.touchedSection!.touchedSectionIndex;
                      setState(() => _touchedIndex = index);
                      widget.onSliceSelected?.call(widget.slices[index]);
                    },
                  ),
                  sections: _buildSections(context, total, chartSize),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _Legend(slices: widget.slices, total: total),
          ],
        );
      },
    );
  }

  List<PieChartSectionData> _buildSections(
    BuildContext context,
    double total,
    double chartSize,
  ) {
    final theme = Theme.of(context);
    final baseRadius = chartSize * 0.22;

    return List<PieChartSectionData>.generate(widget.slices.length, (index) {
      final slice = widget.slices[index];
      final percentage = total == 0 ? 0 : (slice.amount / total) * 100;
      final isTouched = index == _touchedIndex;
      final color = _colorForIndex(index);
      final title = percentage >= 9
          ? '${percentage.toStringAsFixed(0)}%'
          : '${percentage.toStringAsFixed(1)}%';
      return PieChartSectionData(
        color: color,
        value: slice.amount,
        title: title,
        radius: isTouched ? baseRadius + 12 : baseRadius,
        titleStyle: theme.textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      );
    });
  }

  Color _colorForIndex(int index) => _palette[index % _palette.length];
}

class _Legend extends StatelessWidget {
  const _Legend({required this.slices, required this.total});

  final List<CategoryBreakdownSlice> slices;
  final double total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: List<Widget>.generate(slices.length, (index) {
        final slice = slices[index];
        final color = _colorForIndex(index);
        final percentage = total == 0 ? 0 : (slice.amount / total) * 100;
        return SizedBox(
          width: 220,
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slice.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium,
                    ),
                    Text(
                      '${slice.amount.toStringAsFixed(2)} · '
                      '${percentage.toStringAsFixed(1)}%',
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
      }),
    );
  }

  Color _colorForIndex(int index) => _palette[index % _palette.length];
}
