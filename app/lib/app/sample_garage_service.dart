import 'package:app/app/create_conflict.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:shared/sample_garage.dart';
import 'package:shared/time.dart';

final class const SampleGarageService({
  required final VehicleRepo _vehicleRepo,
  final Now _now = DateTime.now,
}) {
  /// Throws [CreateConflict] if the garage is already populated.
  /// Each write is independent, so earlier writes remain if a later one fails.
  Future<void> create() async {
    if ((await _vehicleRepo.listVehicles()).isNotEmpty) throw const CreateConflict();

    final garage = SampleGarage.generate(today: CalendarDate.today(now: _now));
    final vehicle = garage.vehicle;
    await _vehicleRepo.createVehicle(
      id: vehicle.id,
      name: vehicle.name,
      manufactureDate: vehicle.manufactureDate,
      mileageUnit: vehicle.mileageUnit,
    );

    for (final schedule in garage.schedules) {
      await _vehicleRepo.createSchedule(
        schedule.vehicleId,
        id: schedule.id,
        name: schedule.name,
        intervalDistance: schedule.intervalDistance,
        intervalMonths: schedule.intervalMonths,
        details: schedule.details,
      );
    }

    for (final service in garage.services) {
      await _vehicleRepo.createService(
        service.vehicleId,
        id: service.id,
        date: service.date,
        odometer: service.odometer,
        details: service.details,
      );
    }

    for (final operation in garage.operations) {
      await _vehicleRepo.createOperationFromSchedule(
        operation.serviceId,
        id: operation.id,
        scheduleId: operation.scheduleId!,
        details: operation.details,
      );
    }
  }
}
