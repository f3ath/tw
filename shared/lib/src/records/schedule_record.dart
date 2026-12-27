import 'package:shared/src/records/service_record.dart';
import 'package:shared/time.dart';

typedef ScheduleNextDue = ({CalendarDate? date, int? odometer});

class const ScheduleRecord({
  required final String id,
  required final String vehicleId,
  required final String name,
  required final int? intervalDistance,
  required final int? intervalMonths,
  required final String details,
  final bool isArchived = false,
  final ServiceRecord? lastPerformed,
  final ScheduleNextDue? nextDue,
});
