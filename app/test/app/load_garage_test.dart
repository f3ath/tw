import 'package:app/app/load_garage.dart';
import 'package:app/testing/samples.dart' as samples;
import 'package:app/testing/stub.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a slower schedule read preserves vehicle order and schedule ownership', () async {
    final repo = InMemoryVehicleRepo(
      initialVehicles: samples.sampleVehicles,
      initialSchedules: samples.sampleSchedules,
      initialServices: samples.sampleServices,
    );
    final first = repo.pauseNextListSchedules();

    final garage = loadGarage(repo);
    await Future<void>.delayed(Duration.zero);
    first.complete();

    final entries = await garage;
    expect(entries.map((entry) => entry.vehicle.id), samples.sampleVehicles.map((it) => it.id));
    expect(entries.first.schedules, [samples.oilChange]);
    expect(entries.last.schedules, [samples.tireRotation]);
  });
}
