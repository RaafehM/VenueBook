import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:venuebook/presentation/widgets/filters/date_range_filter_chip.dart';

void main() {
  group('Date range helper functions', () {
    test(
      'rangeStartUtc normalizes to local midnight before UTC conversion',
      () {
        final localDate = DateTime(2025, 1, 15, 13, 45);
        final expectedLocalMidnight = DateTime(
          localDate.year,
          localDate.month,
          localDate.day,
        ).toUtc();

        expect(rangeStartUtc(localDate), expectedLocalMidnight);
      },
    );

    test(
      'rangeEndUtc normalizes to local end-of-day before UTC conversion',
      () {
        final localDate = DateTime(2025, 6, 30, 8, 10);
        final expectedLocalEndOfDay = DateTime(
          localDate.year,
          localDate.month,
          localDate.day,
          23,
          59,
          59,
          999,
        ).toUtc();

        expect(rangeEndUtc(localDate), expectedLocalEndOfDay);
      },
    );

    test('resolveLocalRange converts stored UTC values back to local time', () {
      final startUtc = DateTime.utc(2025, 3, 1);
      final endUtc = DateTime.utc(2025, 3, 7, 23, 59, 59, 999);

      final result = resolveLocalRange(startUtc, endUtc);

      expect(result.start, startUtc.toLocal());
      expect(result.end, endUtc.toLocal());
    });

    test('resolveLocalRange clamps start to end when start is after end', () {
      final startUtc = DateTime.utc(2025, 4, 10);
      final endUtc = DateTime.utc(2025, 4, 5);

      final result = resolveLocalRange(startUtc, endUtc);

      expect(result.start, endUtc.toLocal());
      expect(result.end, endUtc.toLocal());
    });
  });
}
