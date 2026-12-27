import 'package:shared/records.dart';
import 'package:shared/time.dart';

abstract interface class VehicleRepo {
  Future<List<VehicleRecord>> list();

  Future<void> create({
    required String id,
    required String name,
    required CalendarDate manufactureDate,
    required MileageUnit mileageUnit,
    String details = '',
  });

  Future<void> update(
    String id, {
    required String name,
    required CalendarDate manufactureDate,
    MileageUnit? mileageUnit,
    String? details,
  });

  Future<void> delete(String id);
}
