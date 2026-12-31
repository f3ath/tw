import 'package:app/app/create_conflict.dart';
import 'package:app/app/sample_garage_service.dart';
import 'package:app/testing/stub.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/sample_garage.dart';
import 'package:shared/time.dart';

void main() {
  final today = CalendarDate(2026, 1, 1);
  late InMemoryVehicleRepo vehicles;
  late InMemoryScheduleRepo schedules;
  late InMemoryServiceRepo services;
  late SampleGarageService sampleGarageService;

  setUp(() {
    vehicles = InMemoryVehicleRepo();
    schedules = InMemoryScheduleRepo();
    services = InMemoryServiceRepo();
    sampleGarageService = SampleGarageService(
      vehicleRepo: vehicles,
      scheduleRepo: schedules,
      serviceRepo: services,
      operationRepo: InMemoryOperationRepo(serviceRepo: services, scheduleRepo: schedules),
      now: today.toDateTime,
    );
  });

  test('creates the sample vehicle with service history linked to each schedule', () async {
    final sample = SampleGarage.generate(today: today);
    await sampleGarageService.create();

    final vehicle = (await vehicles.listVehicles()).single;
    expect(vehicle.name, sample.vehicle.name);
    expect(vehicle.mileageUnit, sample.vehicle.mileageUnit);
    expect(vehicle.manufactureDate, sample.vehicle.manufactureDate);

    final savedSchedules = await schedules.listSchedules(vehicle.id);
    final history = await services.listServices(vehicle.id);
    expect(savedSchedules, hasLength(sample.schedules.length));
    expect(history, hasLength(sample.services.length));
    for (final expected in sample.schedules) {
      final schedule = savedSchedules.singleWhere((s) => s.name == expected.name);
      final service = history.singleWhere((s) => s.operations.single.scheduleId == schedule.id);
      expect(schedule.intervalDistance, expected.intervalDistance);
      expect(service.date, expected.lastPerformed!.date);
      expect(service.odometer, expected.lastPerformed!.odometer);
    }
  });

  test('refuses to add a sample to a populated garage', () async {
    await vehicles.createVehicle(
      id: 'existing',
      name: 'Civic',
      manufactureDate: CalendarDate(2020),
      mileageUnit: .km,
    );

    await expectLater(sampleGarageService.create(), throwsA(isA<CreateConflict>()));
    expect((await vehicles.listVehicles()).single.id, 'existing');
  });
}
