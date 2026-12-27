import 'package:shared/records.dart';

final class VehicleSchedule({
  required final VehicleRecord vehicle,
  required final ScheduleRecord schedule,
}) {
  this {
    if (schedule.vehicleId != vehicle.id) {
      throw ArgumentError.value(
        schedule,
        'schedule',
        'Schedule must belong to vehicle ${vehicle.id}',
      );
    }
  }
}
