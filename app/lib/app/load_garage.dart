import 'package:app/app/vehicle_repo.dart';
import 'package:shared/model.dart';

typedef VehicleWithSchedules = ({Vehicle vehicle, List<ScheduleRecord> schedules});

Future<List<VehicleWithSchedules>> loadGarage(VehicleRepo repo) async {
  Future<VehicleWithSchedules> loadVehicle(VehicleRecord vehicle) async {
    final scheduleRecords = await repo.listSchedules(vehicle.id);
    final serviceRecords = await repo.listServices(vehicle.id);
    return (
      vehicle: Vehicle(vehicle, ServiceHistory(serviceRecords.map((it) => Service(it, [])))),
      schedules: List<ScheduleRecord>.unmodifiable(scheduleRecords),
    );
  }

  /// TODO: Replace with compound call
  final records = await repo.listVehicles();
  return Future.wait(records.map(loadVehicle), eagerError: true);
}
