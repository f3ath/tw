import 'package:postgres/postgres.dart';
import 'package:server/src/services/service_record.dart';
import 'package:shared/model.dart' show MileageUnit;
import 'package:shared/time.dart';

class const VehicleRecord({
  required final String id,
  required final String name,
  required final String details,
  required final String ownerId,
  required final CalendarDate manufactureDate,
  required final MileageUnit mileageUnit,
  final ServiceRecord? lastService,
}) {
  factory fromRow(ResultRow row) => VehicleRecord.fromMap(row.toColumnMap());

  factory fromMap(Map<String, dynamic> map) => VehicleRecord(
    id: map['id'] as String,
    name: map['name'] as String,
    details: map['details'] as String,
    ownerId: map['owner_id'] as String,
    manufactureDate: CalendarDate.fromDateTime(map['manufacture_date'] as DateTime),
    mileageUnit: MileageUnit.values.byName(map['mileage_unit'] as String),
    lastService: map['last_service_id'] == null
        ? null
        : ServiceRecord.fromMap(map, prefix: 'last_service_'),
  );
}
