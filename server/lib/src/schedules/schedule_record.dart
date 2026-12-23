import 'package:postgres/postgres.dart';
import 'package:server/src/services/service_record.dart';

class const ScheduleRecord({
  required final String id,
  required final String vehicleId,
  required final String name,
  required final int? intervalDistance,
  required final int? intervalMonths,
  required final String details,
  final bool isArchived = false,
  final ServiceRecord? lastPerformed,
}) {
  factory fromRow(ResultRow row) => ScheduleRecord.fromMap(row.toColumnMap());

  factory fromMap(Map<String, dynamic> map) => ScheduleRecord(
    id: map['id'] as String,
    vehicleId: map['vehicle_id'] as String,
    name: map['name'] as String,
    intervalDistance: map['interval_distance'] as int?,
    intervalMonths: map['interval_months'] as int?,
    details: map['details'] as String,
    isArchived: map['is_archived'] as bool,
    lastPerformed: map['performed_id'] == null
        ? null
        : ServiceRecord.fromMap(map, prefix: 'performed_'),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'vehicle_id': vehicleId,
    'name': name,
    'interval_distance': intervalDistance,
    'interval_months': intervalMonths,
    'details': details,
    'is_archived': isArchived,
  };
}
