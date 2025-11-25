import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/application/dashboard/chart_data_service.dart';
import 'package:venuebook/presentation/widgets/charts/category_breakdown_pie_chart.dart';
import 'package:venuebook/presentation/widgets/charts/profit_by_location_bar_chart.dart';
import 'package:venuebook/presentation/widgets/charts/sales_expense_line_chart.dart';

void main() {
  testWidgets(
    'SalesExpenseLineChart renders empty message when there is no data',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SalesExpenseLineChart(points: []),
          ),
        ),
      );

      expect(
        find.text('No sales or expenses recorded for this range.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ProfitByLocationBarChart shows empty message for empty data',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProfitByLocationBarChart(entries: []),
          ),
        ),
      );

      expect(
        find.text('No location data available for this range.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ExpenseBreakdownPieChart lists slices with percentages',
    (tester) async {
      final slices = [
        const CategoryBreakdownSlice(
          id: 'supplies',
          label: 'Supplies',
          amount: 200,
        ),
        const CategoryBreakdownSlice(
          id: 'rent',
          label: 'Rent',
          amount: 100,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpenseBreakdownPieChart(slices: slices),
          ),
        ),
      );

      expect(find.text('Supplies'), findsOneWidget);
      expect(find.textContaining('200.00'), findsWidgets);
      expect(find.text('Rent'), findsOneWidget);
    },
  );
}

