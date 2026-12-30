import 'package:shared/model.dart';
import 'package:shared/resource_id.dart';
import 'package:shared/time.dart';

final class SampleGarage {
  final VehicleRecord vehicle;
  final List<ScheduleRecord> schedules;
  final List<ServiceRecord> services;
  final List<OperationRecord> operations;

  const new _(this.vehicle, this.schedules, this.services, this.operations);

  factory generate({required CalendarDate today}) {
    final vehicleId = ResourceId.generate();
    final history = [
      _MaintenanceEntry.generate(
        vehicleId,
        'Oil change',
        today.addDays(-240),
        odometer: 89_500,
        interval: 10_000,
      ),
      _MaintenanceEntry.generate(
        vehicleId,
        'Tire rotation',
        today.addDays(-110),
        odometer: 95_250,
        interval: 5_000,
      ),
      _MaintenanceEntry.generate(
        vehicleId,
        'Air filter replacement',
        today.addDays(-1),
        odometer: 100_000,
        interval: 20_000,
      ),
    ];
    final latest = history.last.service;
    final vehicle = VehicleRecord(
      vehicleId,
      name: 'My Toyota (Sample)',
      manufactureDate: CalendarDate(today.year - 8),
      mileageUnit: .km,
      odometer: Odometer(date: latest.date, value: latest.odometer),
    );
    return SampleGarage._(
      vehicle,
      List.unmodifiable(history.map((entry) => entry.schedule)),
      List.unmodifiable(history.map((entry) => entry.service)),
      List.unmodifiable(history.map((entry) => entry.operation)),
    );
  }
}

final class const _MaintenanceEntry(
  final ScheduleRecord schedule,
  final ServiceRecord service,
  final OperationRecord operation,
) {
  factory generate(
    String vehicleId,
    String name,
    CalendarDate date, {
    required int odometer,
    required int interval,
  }) {
    final scheduleId = ResourceId.generate();
    final serviceId = ResourceId.generate();
    final operation = OperationRecord(
      ResourceId.generate(),
      serviceId: serviceId,
      scheduleId: scheduleId,
      name: name,
      details: '',
    );
    final service = ServiceRecord(
      serviceId,
      vehicleId: vehicleId,
      date: date,
      odometer: odometer,
      details: name,
      operations: List.unmodifiable([operation]),
    );
    final schedule = ScheduleRecord(
      id: scheduleId,
      vehicleId: vehicleId,
      name: name,
      intervalDistance: interval,
      intervalMonths: null,
      details: '',
      lastPerformed: service,
      nextDue: (date: null, odometer: odometer + interval),
    );
    return _MaintenanceEntry(schedule, service, operation);
  }
}
