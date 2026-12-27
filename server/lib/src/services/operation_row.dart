import 'package:postgres/postgres.dart';

class const OperationRow({
  required final String id,
  required final String serviceId,
  required final String name,
  required final String details,
  final String? scheduleId,
}) {
  factory fromRow(ResultRow row) => OperationRow.fromMap(row.toColumnMap());

  factory fromMap(Map<String, dynamic> map) => OperationRow(
    id: map['id'] as String,
    serviceId: map['service_id'] as String,
    name: map['name'] as String,
    details: map['details'] as String,
    scheduleId: map['schedule_id'] as String?,
  );
}
