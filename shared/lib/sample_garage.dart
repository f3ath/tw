import 'package:shared/model.dart';
import 'package:shared/records.dart';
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
    VehicleRecord car([Odometer? reading]) => VehicleRecord(
      vehicleId,
      name: 'My Toyota (Sample)',
      manufactureDate: CalendarDate(today.year - 8),
      mileageUnit: .km,
      odometer: reading,
    );

    final schedules = <ScheduleRecord>[];
    final services = <ServiceRecord>[];
    for (final item in _maintenance) {
      final schedule = ScheduleRecord(
        id: ResourceId.generate(),
        vehicleId: vehicleId,
        name: item.name,
        intervalDistance: item.interval,
        intervalMonths: null,
        details: '',
      );
      schedules.add(schedule);
      services.add(_service(schedule, today.addDays(-item.daysAgo), item.odometer));
    }

    final snapshot = Vehicle(record: car(), schedules: schedules, services: services);
    return SampleGarage._(
      car(snapshot.odometer),
      List.unmodifiable(snapshot.schedules.map(_scheduleRecord)),
      snapshot.services,
      List.unmodifiable(snapshot.services.expand((service) => service.operations)),
    );
  }
}

const _maintenance = [
  (name: 'Oil change', daysAgo: 240, odometer: 89_500, interval: 10_000),
  (name: 'Tire rotation', daysAgo: 110, odometer: 95_250, interval: 5_000),
  (name: 'Air filter replacement', daysAgo: 1, odometer: 100_000, interval: 20_000),
];

ServiceRecord _service(ScheduleRecord schedule, CalendarDate date, int odometer) {
  final serviceId = ResourceId.generate();
  final operation = OperationRecord(
    ResourceId.generate(),
    serviceId: serviceId,
    scheduleId: schedule.id,
    name: schedule.name,
    details: '',
  );
  return ServiceRecord(
    serviceId,
    vehicleId: schedule.vehicleId,
    date: date,
    odometer: odometer,
    details: schedule.name,
    operations: [operation],
  );
}

// Keep sample records compatible with the API while it includes derived fields.
ScheduleRecord _scheduleRecord(Schedule schedule) => ScheduleRecord(
  id: schedule.record.id,
  vehicleId: schedule.record.vehicleId,
  name: schedule.record.name,
  intervalDistance: schedule.record.intervalDistance,
  intervalMonths: schedule.record.intervalMonths,
  details: schedule.record.details,
  isArchived: schedule.record.isArchived,
  lastPerformed: schedule.lastPerformed,
  nextDue: schedule.nextDue,
);
