import 'package:app/app/schedule_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:shared/model.dart';

typedef VehicleWithSchedules = ({Vehicle vehicle, List<Schedule> schedules});

Future<List<VehicleWithSchedules>> loadGarage(VehicleRepo vehicles, ScheduleRepo schedules) async {
  Future<VehicleWithSchedules> loadVehicle(Vehicle vehicle) async {
    final items = await schedules.list(vehicle.id);
    return (vehicle: vehicle, schedules: List<Schedule>.unmodifiable(items));
  }

  final items = await vehicles.list();
  return Future.wait(items.map(loadVehicle), eagerError: true);
}
