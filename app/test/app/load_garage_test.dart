import 'package:app/app/load_garage.dart';
import 'package:app/testing/samples.dart' as samples;
import 'package:app/testing/stub.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a slower schedule read preserves vehicle order and schedule ownership', () async {
    final vehicles = InMemoryVehicleRepo(initialVehicles: samples.sampleVehicles);
    final schedules = InMemoryScheduleRepo(initialSchedules: samples.sampleSchedules);
    final services = InMemoryServiceRepo(initialServices: samples.sampleServices);
    final first = schedules.pauseNextListSchedules();

    final garage = loadGarage(vehicles, schedules, services);
    await Future<void>.delayed(Duration.zero);
    first.complete();

    final entries = await garage;
    expect(entries.map((entry) => entry.vehicle.id), samples.sampleVehicles.map((it) => it.id));
    expect(entries.first.schedules, [samples.oilChange]);
    expect(entries.last.schedules, [samples.tireRotation]);
  });
}
