import 'package:postgres/postgres.dart';
import 'package:shared/time.dart';

class const ServiceRecord({
  required final String id,
  required final String vehicleId,
  required final CalendarDate date,
  required final int odometer,
  required final String details,
}) {
  factory fromRow(ResultRow row, {String prefix = ''}) =>
      ServiceRecord.fromMap(row.toColumnMap(), prefix: prefix);

  factory fromMap(Map<String, dynamic> map, {String prefix = ''}) {
    T read<T>(String column) => map['$prefix$column'] as T;

    return ServiceRecord(
      id: read('id'),
      vehicleId: read('vehicle_id'),
      date: CalendarDate.fromDateTime(read('date')),
      odometer: read('odometer'),
      details: read('details'),
    );
  }
}
