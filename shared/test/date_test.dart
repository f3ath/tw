import 'package:shared/time.dart';
import 'package:test/test.dart';

void main() {
  test('date-only values preserve calendar components', () {
    final date = CalendarDate.tryParse('2026-11-01')!;
    expect(date, CalendarDate(2026, 11, 1));
  });

  test('reject invalid dates and timestamps', () {
    for (final value in [null, 123, '', '2026-02-30', '2026-1-1', '2026-11-01T00:00:00Z']) {
      expect(CalendarDate.tryParse(value), isNull, reason: '$value');
    }
  });
}
