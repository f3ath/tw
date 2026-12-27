import 'package:shared/src/records/mileage_unit.dart';
import 'package:shared/time.dart';

class const VehicleRecord(
  final String id, {
  required final String name,
  required final CalendarDate manufactureDate,
  required final MileageUnit mileageUnit,
  final String details = '',
  final Odometer? odometer,
});

final class const Odometer({required final CalendarDate date, required final int value});
