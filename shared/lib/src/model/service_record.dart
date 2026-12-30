import 'package:shared/time.dart';

import 'operation_record.dart';

class const ServiceRecord(
  final String id, {
  required final String vehicleId,
  required final CalendarDate date,
  required final int odometer,
  required final String details,
  final List<OperationRecord> operations = const [],
});
