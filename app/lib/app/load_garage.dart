import 'package:app/app/schedule_repo.dart';
import 'package:app/app/service_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:shared/model.dart';

typedef VehicleWithSchedules = ({Vehicle vehicle, List<ScheduleRecord> schedules});

Future<List<VehicleWithSchedules>> loadGarage(
  VehicleRepo vehicles,
  ScheduleRepo schedules,
  ServiceRepo services,
) async {
  Future<VehicleWithSchedules> loadVehicle(VehicleRecord vehicle) async {
    final scheduleRecords = await schedules.listSchedules(vehicle.id);
    final serviceRecords = await services.listServices(vehicle.id);
    return (
      vehicle: Vehicle(vehicle, ServiceHistory(serviceRecords.map((it) => Service(it, [])))),
      schedules: List<ScheduleRecord>.unmodifiable(scheduleRecords),
    );
  }

  /// TODO: Replace with compound call
  final records = await vehicles.listVehicles();
  return Future.wait(records.map(loadVehicle), eagerError: true);
}
