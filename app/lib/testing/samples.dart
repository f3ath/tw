import 'package:shared/records.dart';
import 'package:shared/time.dart';

const sampleUser = UserRecord('user-0', name: 'Begelme Ashambe', email: 'begelme@example.com');

final santaFe = VehicleRecord(
  'vehicle-0',
  name: 'Santa Fe',
  manufactureDate: CalendarDate(2013),
  mileageUnit: .km,
);

final fourRunner = VehicleRecord(
  'vehicle-1',
  name: '4Runner',
  manufactureDate: CalendarDate(2022),
  mileageUnit: .mi,
);

final sampleVehicles = List<VehicleRecord>.unmodifiable([santaFe, fourRunner]);

final oilChange = ScheduleRecord(
  id: 'schedule-0',
  vehicleId: santaFe.id,
  name: 'Oil change',
  intervalDistance: 10000,
  intervalMonths: 12,
  details: 'Replace engine oil and filter',
);

final tireRotation = ScheduleRecord(
  id: 'schedule-1',
  vehicleId: fourRunner.id,
  name: 'Tire rotation',
  intervalDistance: 5000,
  intervalMonths: 6,
  details: '',
);

final sampleSchedules = List<ScheduleRecord>.unmodifiable([oilChange, tireRotation]);

final santaFeOilService = ServiceRecord(
  'service-0',
  vehicleId: santaFe.id,
  date: CalendarDate(2026, 11, 1),
  odometer: 120000,
  details: 'Changed engine oil and filter',
);

final fourRunnerTireService = ServiceRecord(
  'service-1',
  vehicleId: fourRunner.id,
  date: CalendarDate(2026, 10, 15),
  odometer: 45000,
  details: '',
);

final sampleServices = List<ServiceRecord>.unmodifiable([santaFeOilService, fourRunnerTireService]);

final oilChangeOperation = OperationRecord(
  'operation-0',
  serviceId: santaFeOilService.id,
  scheduleId: oilChange.id,
  name: oilChange.name,
  details: oilChange.details,
);

final brakeInspectionOperation = OperationRecord(
  'operation-1',
  serviceId: santaFeOilService.id,
  name: 'Brake inspection',
  details: '',
);

final tireRotationOperation = OperationRecord(
  'operation-2',
  serviceId: fourRunnerTireService.id,
  scheduleId: tireRotation.id,
  name: tireRotation.name,
  details: tireRotation.details,
);

final sampleOperations = List<OperationRecord>.unmodifiable([
  oilChangeOperation,
  brakeInspectionOperation,
  tireRotationOperation,
]);
