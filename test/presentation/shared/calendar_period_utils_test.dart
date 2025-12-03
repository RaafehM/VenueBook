import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/shared/calendar_period_utils.dart';

void main() {
  group('Calendar Period Utils', () {
    group('startOfCurrentWeek', () {
      test('returns Monday when given a Monday', () {
        final monday = DateTime(2025, 1, 27); // Monday, Jan 27, 2025
        final result = startOfCurrentWeek(monday);
        expect(result, DateTime(2025, 1, 27));
      });

      test('returns Monday when given a Wednesday', () {
        final wednesday = DateTime(2025, 1, 29); // Wednesday, Jan 29, 2025
        final result = startOfCurrentWeek(wednesday);
        expect(result, DateTime(2025, 1, 27)); // Monday
      });

      test('returns Monday when given a Sunday', () {
        final sunday = DateTime(2025, 2, 2); // Sunday, Feb 2, 2025
        final result = startOfCurrentWeek(sunday);
        expect(result, DateTime(2025, 1, 27)); // Monday of that week
      });

      test('handles week spanning month boundary', () {
        final thursday = DateTime(2025, 1, 30); // Thursday, Jan 30, 2025
        final result = startOfCurrentWeek(thursday);
        expect(result, DateTime(2025, 1, 27)); // Monday, Jan 27
      });
    });

    group('endOfCurrentWeek', () {
      test('returns Sunday when given a Monday', () {
        final monday = DateTime(2025, 1, 27); // Monday, Jan 27, 2025
        final result = endOfCurrentWeek(monday);
        expect(result, DateTime(2025, 2, 2, 23, 59, 59, 999)); // Sunday
      });

      test('returns Sunday when given a Wednesday', () {
        final wednesday = DateTime(2025, 1, 29); // Wednesday, Jan 29, 2025
        final result = endOfCurrentWeek(wednesday);
        expect(result, DateTime(2025, 2, 2, 23, 59, 59, 999)); // Sunday
      });

      test('returns Sunday when given a Sunday', () {
        final sunday = DateTime(2025, 2, 2); // Sunday, Feb 2, 2025
        final result = endOfCurrentWeek(sunday);
        expect(result, DateTime(2025, 2, 2, 23, 59, 59, 999)); // Same Sunday
      });
    });

    group('startOfCurrentMonth', () {
      test('returns first day of month', () {
        final date = DateTime(2025, 3, 15);
        final result = startOfCurrentMonth(date);
        expect(result, DateTime(2025, 3, 1));
      });

      test('handles January correctly', () {
        final date = DateTime(2025, 1, 31);
        final result = startOfCurrentMonth(date);
        expect(result, DateTime(2025, 1, 1));
      });

      test('handles December correctly', () {
        final date = DateTime(2025, 12, 25);
        final result = startOfCurrentMonth(date);
        expect(result, DateTime(2025, 12, 1));
      });
    });

    group('endOfCurrentMonth', () {
      test('returns last day of month with correct time', () {
        final date = DateTime(2025, 3, 15);
        final result = endOfCurrentMonth(date);
        expect(result, DateTime(2025, 3, 31, 23, 59, 59, 999));
      });

      test('handles February in non-leap year', () {
        final date = DateTime(2025, 2, 15);
        final result = endOfCurrentMonth(date);
        expect(result, DateTime(2025, 2, 28, 23, 59, 59, 999));
      });

      test('handles February in leap year', () {
        final date = DateTime(2024, 2, 15);
        final result = endOfCurrentMonth(date);
        expect(result, DateTime(2024, 2, 29, 23, 59, 59, 999));
      });

      test('handles months with 30 days', () {
        final date = DateTime(2025, 4, 15);
        final result = endOfCurrentMonth(date);
        expect(result, DateTime(2025, 4, 30, 23, 59, 59, 999));
      });
    });

    group('startOfCurrentQuarter', () {
      test('returns first day of Q1 (January)', () {
        final date = DateTime(2025, 1, 15);
        final result = startOfCurrentQuarter(date);
        expect(result, DateTime(2025, 1, 1));
      });

      test('returns first day of Q1 (March)', () {
        final date = DateTime(2025, 3, 15);
        final result = startOfCurrentQuarter(date);
        expect(result, DateTime(2025, 1, 1));
      });

      test('returns first day of Q2 (April)', () {
        final date = DateTime(2025, 4, 15);
        final result = startOfCurrentQuarter(date);
        expect(result, DateTime(2025, 4, 1));
      });

      test('returns first day of Q2 (June)', () {
        final date = DateTime(2025, 6, 15);
        final result = startOfCurrentQuarter(date);
        expect(result, DateTime(2025, 4, 1));
      });

      test('returns first day of Q3 (July)', () {
        final date = DateTime(2025, 7, 15);
        final result = startOfCurrentQuarter(date);
        expect(result, DateTime(2025, 7, 1));
      });

      test('returns first day of Q4 (October)', () {
        final date = DateTime(2025, 10, 15);
        final result = startOfCurrentQuarter(date);
        expect(result, DateTime(2025, 10, 1));
      });
    });

    group('endOfCurrentQuarter', () {
      test('returns last day of Q1 (March 31)', () {
        final date = DateTime(2025, 1, 15);
        final result = endOfCurrentQuarter(date);
        expect(result, DateTime(2025, 3, 31, 23, 59, 59, 999));
      });

      test('returns last day of Q2 (June 30)', () {
        final date = DateTime(2025, 4, 15);
        final result = endOfCurrentQuarter(date);
        expect(result, DateTime(2025, 6, 30, 23, 59, 59, 999));
      });

      test('returns last day of Q3 (September 30)', () {
        final date = DateTime(2025, 7, 15);
        final result = endOfCurrentQuarter(date);
        expect(result, DateTime(2025, 9, 30, 23, 59, 59, 999));
      });

      test('returns last day of Q4 (December 31)', () {
        final date = DateTime(2025, 10, 15);
        final result = endOfCurrentQuarter(date);
        expect(result, DateTime(2025, 12, 31, 23, 59, 59, 999));
      });
    });

    group('startOfCurrentYear', () {
      test('returns January 1', () {
        final date = DateTime(2025, 6, 15);
        final result = startOfCurrentYear(date);
        expect(result, DateTime(2025, 1, 1));
      });

      test('returns January 1 when given January 1', () {
        final date = DateTime(2025, 1, 1);
        final result = startOfCurrentYear(date);
        expect(result, DateTime(2025, 1, 1));
      });

      test('returns January 1 when given December 31', () {
        final date = DateTime(2025, 12, 31);
        final result = startOfCurrentYear(date);
        expect(result, DateTime(2025, 1, 1));
      });
    });

    group('endOfCurrentYear', () {
      test('returns December 31 with correct time', () {
        final date = DateTime(2025, 6, 15);
        final result = endOfCurrentYear(date);
        expect(result, DateTime(2025, 12, 31, 23, 59, 59, 999));
      });

      test('returns December 31 when given January 1', () {
        final date = DateTime(2025, 1, 1);
        final result = endOfCurrentYear(date);
        expect(result, DateTime(2025, 12, 31, 23, 59, 59, 999));
      });

      test('returns December 31 when given December 31', () {
        final date = DateTime(2025, 12, 31);
        final result = endOfCurrentYear(date);
        expect(result, DateTime(2025, 12, 31, 23, 59, 59, 999));
      });
    });
  });
}

