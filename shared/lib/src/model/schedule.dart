import 'package:shared/records.dart';
import 'package:shared/time.dart';

final class Schedule({
  required final ScheduleRecord record,
  required CalendarDate manufactureDate,
  required final ServiceRecord? lastPerformed,
}) {
  final ScheduleNextDue nextDue = calculateNextDue(
    manufactureDate: manufactureDate,
    months: record.intervalMonths,
    distance: record.intervalDistance,
    lastDate: lastPerformed?.date,
    lastOdometer: lastPerformed?.odometer,
  );

  /// Also used by the server while it supplies due values to older clients.
  static ScheduleNextDue calculateNextDue({
    required CalendarDate manufactureDate,
    required int? months,
    required int? distance,
    required CalendarDate? lastDate,
    required int? lastOdometer,
  }) {
    final baseDate = lastDate ?? manufactureDate;
    return (
      date: months == null ? null : baseDate.addDays(30 * months),
      odometer: distance == null ? null : (lastOdometer ?? 0) + distance,
    );
  }
}
