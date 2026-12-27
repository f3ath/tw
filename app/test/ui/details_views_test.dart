import 'package:app/app/vehicle_schedule.dart';
import 'package:app/testing/samples.dart' as samples;
import 'package:app/ui/operations/operation_card.dart';
import 'package:app/ui/schedules/schedule_card.dart';
import 'package:app/ui/schedules/schedule_summary.dart';
import 'package:app/ui/services/service_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/records.dart';

void main() {
  const details = '## Brakes\n- Check pads';
  final vehicle = samples.santaFe;
  final schedule = ScheduleRecord(
    id: 'inspection',
    vehicleId: vehicle.id,
    name: 'Inspection',
    intervalDistance: null,
    intervalMonths: 6,
    details: details,
  );

  final service = ServiceRecord(
    'service',
    vehicleId: vehicle.id,
    date: samples.santaFeOilService.date,
    odometer: 120000,
    details: details,
  );
  final operation = OperationRecord(
    'operation',
    serviceId: service.id,
    name: 'Inspection',
    details: details,
  );

  final views = <String, Widget>{
    'service card': ServiceCard(
      service: service,
      mileageUnit: vehicle.mileageUnit,
      onAction: (_) {},
    ),
    'operation card': OperationCard(operation: operation, onAction: (_) {}),
    'schedule card': ScheduleCard(
      schedule: schedule,
      mileageUnit: vehicle.mileageUnit,
      onAction: (_) {},
    ),
    'schedule summary': ScheduleSummary(
      vehicleSchedule: VehicleSchedule(vehicle: vehicle, schedule: schedule),
    ),
  };

  for (final MapEntry(key: name, value: view) in views.entries) {
    testWidgets('$name renders Markdown in details', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: view)));

      expect(find.text('Brakes', findRichText: true), findsOneWidget);
      expect(find.text('Check pads', findRichText: true), findsOneWidget);
    });
  }
}
