import 'package:app/app/schedule_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:shared/records.dart';

typedef VehicleWithSchedules = ({VehicleRecord vehicle, List<ScheduleRecord> schedules});

Future<List<VehicleWithSchedules>> loadGarage(VehicleRepo vehicles, ScheduleRepo schedules) async {
  Future<VehicleWithSchedules> loadVehicle(VehicleRecord vehicle) async {
    final items = await schedules.list(vehicle.id);
    return (vehicle: vehicle, schedules: List<ScheduleRecord>.unmodifiable(items));
  }

  final items = await vehicles.list();
  return Future.wait(items.map(loadVehicle), eagerError: true);
}
