import 'package:shared/model.dart';
import 'package:shared/resource_id.dart';
import 'package:shared/sample_garage.dart';
import 'package:shared/time.dart';
import 'package:test/test.dart';

void main() {
  final today = CalendarDate(2026, 1, 1);

  test('sample schedules are due 500 km ago, in 250 km and in 20,000 km', () {
    final garage = SampleGarage.generate(today: today);
    expect(garage.vehicle.mileageUnit, MileageUnit.km);
    expect(garage.vehicle.odometer?.value, 100_000);
    expect(
      garage.schedules.map((s) => (s.name, s.nextDue?.odometer)),
      unorderedEquals([
        ('Oil change', 99_500),
        ('Tire rotation', 100_250),
        ('Air filter replacement', 120_000),
      ]),
    );
  });

  test('each schedule is backed by a completed service on the sample vehicle', () {
    final garage = SampleGarage.generate(today: today);
    expect(garage.services, hasLength(3));
    expect(garage.operations, hasLength(3));
    for (final schedule in garage.schedules) {
      final operation = garage.operations.singleWhere((op) => op.scheduleId == schedule.id);
      final service = garage.services.singleWhere((s) => s.id == operation.serviceId);
      expect(schedule.vehicleId, garage.vehicle.id);
      expect(service.vehicleId, garage.vehicle.id);
      expect(service.date, greaterThanOrEqualTo(garage.vehicle.manufactureDate));
      expect(service.date, lessThanOrEqualTo(today));
      expect(schedule.lastPerformed?.id, service.id);
      expect(schedule.nextDue?.odometer, service.odometer + schedule.intervalDistance!);
    }
  });

  test('each generation uses fresh resource IDs', () {
    final ids = [
      ..._resourceIds(SampleGarage.generate(today: today)),
      ..._resourceIds(SampleGarage.generate(today: today)),
    ];
    expect(ids.every(ResourceId.isValid), isTrue);
    expect(ids.toSet(), hasLength(ids.length));
  });
}

List<String> _resourceIds(SampleGarage garage) => [
  garage.vehicle.id,
  for (final schedule in garage.schedules) schedule.id,
  for (final service in garage.services) service.id,
  for (final operation in garage.operations) operation.id,
];
