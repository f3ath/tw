import 'package:shared/model.dart';
import 'package:shared/records.dart'
    show OperationRecord, ScheduleRecord, ServiceRecord, VehicleRecord;
import 'package:shared/time.dart';
import 'package:test/test.dart';

void main() {
  test('empty history ignores the legacy reading and starts intervals at manufacture and zero', () {
    final vehicle = Vehicle(
      record: _car(odometer: Odometer(date: CalendarDate(2021), value: 4000)),
      schedules: [_oil],
      services: [],
    );

    expect(vehicle.odometer, isNull);
    final schedule = vehicle.schedules.single;
    expect(schedule.lastPerformed, isNull);
    expect(schedule.nextDue, (date: CalendarDate(2020, 8, 9), odometer: 5000));
  });

  test('equal zero readings keep the latest date even when history is unordered', () {
    final latest = _service('latest', CalendarDate(2023), 0);
    final vehicle = Vehicle(
      record: _car(),
      schedules: [],
      services: [
        _service('middle', CalendarDate(2022), 0),
        latest,
        _service('first', CalendarDate(2021), 0),
      ],
    );

    expect(vehicle.odometer?.value, 0);
    expect(vehicle.odometer?.date, latest.date);
  });

  test('an accepted future service counts even without linked operations', () {
    final future = _service('future', CalendarDate(2099), 8000, links: [null]);
    final vehicle = Vehicle(record: _car(), schedules: [_oil], services: [future]);

    expect(vehicle.odometer?.date, future.date);
    expect(vehicle.odometer?.value, 8000);
    expect(vehicle.schedules.single.lastPerformed, isNull);
  });

  group('linked maintenance', _linkedMaintenance);
  group('rebuilt history', _rebuiltHistory);
  group('immutable snapshots', _immutableSnapshots);
}

void _immutableSnapshots() {
  test('changing the input lists leaves the snapshot and its linked work intact', () {
    final operations = [
      const OperationRecord('op', serviceId: 'work', name: 'Oil', scheduleId: 'oil', details: ''),
    ];
    final services = [
      ServiceRecord(
        'work',
        vehicleId: 'car',
        date: CalendarDate(2023),
        odometer: 12000,
        details: 'Inspection',
        operations: operations,
      ),
    ];
    final schedules = [_oil];
    final vehicle = Vehicle(record: _car(), schedules: schedules, services: services);

    operations.clear();
    services.clear();
    schedules.clear();

    expect(vehicle.services.single.operations.single.id, 'op');
    expect(vehicle.schedules.single.lastPerformed?.operations.single.id, 'op');
  });

  test('schedules, history and nested operations reject mutation', () {
    final service = _service('work', CalendarDate(2023), 12000, links: ['oil']);
    final vehicle = Vehicle(record: _car(), schedules: [_oil], services: [service]);

    expect(vehicle.schedules.clear, throwsUnsupportedError);
    expect(vehicle.services.clear, throwsUnsupportedError);
    expect(vehicle.services.single.operations.clear, throwsUnsupportedError);
    expect(vehicle.schedules.single.lastPerformed!.operations.clear, throwsUnsupportedError);
  });
}

void _linkedMaintenance() {
  test('the last oil change determines both intervals despite a newer unrelated service', () {
    final linked = _service('linked', CalendarDate(2023, 8, 31), 12000, links: ['oil']);
    final newer = _service('newer', CalendarDate(2024, 2, 10), 12500);
    final older = _service('older', CalendarDate(2022), 7000, links: ['oil']);
    final vehicle = Vehicle(record: _car(), schedules: [_oil], services: [newer, linked, older]);

    expect(vehicle.odometer?.value, 12500);
    final oil = vehicle.schedules.single;
    expect(oil.lastPerformed?.id, linked.id);
    expect(oil.nextDue, (date: CalendarDate(2024, 2, 27), odometer: 17000));
  });

  test(
    'one service advances each linked schedule in schedule order, omitting absent intervals',
    () {
      final service = _service('both', CalendarDate(2024, 1, 31), 3000, links: ['tires', 'filter']);
      final vehicle = Vehicle(record: _car(), schedules: [_filter, _tires], services: [service]);

      expect(vehicle.schedules.map((s) => s.record.id), ['filter', 'tires']);
      expect(vehicle.schedules.map((s) => s.lastPerformed?.id), [service.id, service.id]);
      expect(vehicle.schedules.first.nextDue, (date: CalendarDate(2024, 3, 1), odometer: null));
      expect(vehicle.schedules.last.nextDue, (date: null, odometer: 13000));
    },
  );

  test('changing the mileage unit keeps the recorded and due numbers', () {
    final service = _service('service', CalendarDate(2023), 500, links: ['oil']);
    for (final unit in MileageUnit.values) {
      final vehicle = Vehicle(
        record: _car(unit: unit),
        schedules: [_oil],
        services: [service],
      );
      expect(vehicle.record.mileageUnit, unit);
      expect(vehicle.odometer?.value, 500);
      expect(vehicle.schedules.single.nextDue.odometer, 5500);
    }
  });
}

void _rebuiltHistory() {
  final first = _service('first', CalendarDate(2021), 1000, links: ['oil']);
  final last = _service('last', CalendarDate(2022), 2000, links: ['oil']);
  final unrelated = _service('inspection', CalendarDate(2025), 4000);
  final staleOil = _schedule(
    'oil',
    distance: 5000,
    months: 6,
    lastPerformed: last,
    nextDue: (date: CalendarDate(2022, 6, 30), odometer: 7000),
  );

  Vehicle rebuild(List<ServiceRecord> history) =>
      Vehicle(record: _car(), schedules: [staleOil, _tires], services: [...history, unrelated]);

  test('an edited historical date can change which service was last linked', () {
    final edited = _service(first.id, CalendarDate(2024), 3000, links: ['oil']);
    final vehicle = rebuild([last, edited]);

    expect(vehicle.odometer?.value, 4000);
    expect(vehicle.schedules.first.lastPerformed?.id, first.id);
    expect(vehicle.schedules.first.nextDue, (date: CalendarDate(2024, 6, 29), odometer: 8000));
  });

  test('deleting the latest linked service restores the prior one despite stale fields', () {
    final oil = rebuild([first]).schedules.first;

    expect(oil.lastPerformed?.id, first.id);
    expect(oil.nextDue, (date: CalendarDate(2021, 6, 30), odometer: 6000));
  });

  test('reassigning the only operation moves its service to the new schedule', () {
    final reassigned = _service(last.id, last.date, last.odometer, links: ['tires']);
    final schedules = rebuild([reassigned]).schedules;

    expect(schedules.first.lastPerformed, isNull);
    expect(schedules.first.nextDue, (date: CalendarDate(2020, 8, 9), odometer: 5000));
    expect(schedules.last.lastPerformed?.id, last.id);
    expect(schedules.last.nextDue.odometer, 12000);
  });
}

VehicleRecord _car({MileageUnit unit = .km, Odometer? odometer}) => VehicleRecord(
  'car',
  name: 'Civic',
  manufactureDate: CalendarDate(2020, 2, 11),
  mileageUnit: unit,
  odometer: odometer,
);

final _oil = _schedule('oil', distance: 5000, months: 6);
final _tires = _schedule('tires', distance: 10000);
final _filter = _schedule('filter', months: 1);

ScheduleRecord _schedule(
  String id, {
  int? distance,
  int? months,
  ServiceRecord? lastPerformed,
  ScheduleNextDue? nextDue,
}) => ScheduleRecord(
  id: id,
  vehicleId: 'car',
  name: id,
  intervalDistance: distance,
  intervalMonths: months,
  details: '',
  lastPerformed: lastPerformed,
  nextDue: nextDue,
);

ServiceRecord _service(
  String id,
  CalendarDate date,
  int odometer, {
  List<String?> links = const [],
}) => ServiceRecord(
  id,
  vehicleId: 'car',
  date: date,
  odometer: odometer,
  details: '',
  operations: [
    for (final (index, scheduleId) in links.indexed)
      OperationRecord(
        '$id-$index',
        serviceId: id,
        name: 'Maintenance',
        scheduleId: scheduleId,
        details: '',
      ),
  ],
);
