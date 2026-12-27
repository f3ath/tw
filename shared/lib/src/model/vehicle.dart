import 'dart:collection';

import 'package:shared/records.dart';
import 'package:shared/src/model/schedule.dart';

/// A snapshot of one vehicle, built from its schedules and complete service history.
final class Vehicle {
  final VehicleRecord record;
  final List<Schedule> schedules;
  final List<ServiceRecord> services;
  final Odometer? odometer;

  new _(this.record, this.schedules, this.services, this.odometer);

  factory({
    required VehicleRecord record,
    required Iterable<ScheduleRecord> schedules,
    required Iterable<ServiceRecord> services,
  }) {
    final history = <ServiceRecord>[];
    final latestBySchedule = <String, ServiceRecord>{};
    ServiceRecord? latest;
    for (final service in services) {
      history.add(service);
      latest = _later(latest, service);
      for (final operation in service.operations) {
        final id = operation.scheduleId;
        if (id != null) latestBySchedule[id] = _later(latestBySchedule[id], service);
      }
    }

    Schedule buildSchedule(ScheduleRecord schedule) => Schedule(
      record: schedule,
      manufactureDate: record.manufactureDate,
      lastPerformed: latestBySchedule[schedule.id],
    );

    return Vehicle._(
      record,
      List.unmodifiable(schedules.map(buildSchedule)),
      UnmodifiableListView(history),
      latest == null ? null : Odometer(date: latest.date, value: latest.odometer),
    );
  }

  static ServiceRecord _later(ServiceRecord? current, ServiceRecord candidate) =>
      current == null || candidate.date > current.date ? candidate : current;
}
