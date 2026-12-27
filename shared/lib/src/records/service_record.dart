import 'package:shared/src/records/operation_record.dart';
import 'package:shared/time.dart';

class ServiceRecord(
  final String id, {
  required final String vehicleId,
  required final CalendarDate date,
  required final int odometer,
  required final String details,
  Iterable<OperationRecord> operations = const [],
}) {
  final List<OperationRecord> operations = List.unmodifiable(operations);
}
