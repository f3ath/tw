import 'package:shared/model.dart';
import 'package:shared/time.dart';

abstract interface class VehicleRepo {
  Future<List<VehicleRecord>> listVehicles();

  Future<void> createVehicle({
    required String id,
    required String name,
    required CalendarDate manufactureDate,
    required MileageUnit mileageUnit,
    String details = '',
  });

  Future<void> updateVehicle(
    String id, {
    required String name,
    required CalendarDate manufactureDate,
    MileageUnit? mileageUnit,
    String? details,
  });

  Future<void> deleteVehicle(String id);
}
