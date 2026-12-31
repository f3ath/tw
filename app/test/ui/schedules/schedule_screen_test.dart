import 'package:app/testing/samples.dart' as samples;
import 'package:app/testing/stub.dart';
import 'package:app/ui/delete_confirmation_dialog.dart';
import 'package:app/ui/schedules/schedule_form_screen.dart';
import 'package:app/ui/schedules/schedule_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/model.dart';

import '../../robots.dart';
import '../test_dependencies.dart';

void main() {
  group('ScheduleScreen', () {
    testWidgets('shows only the selected vehicle schedules after loading', (tester) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: samples.sampleSchedules);
      final pending = harness.repo.pauseNextListSchedules();
      await harness.pumpScreen(tester);

      expect(find.byKey(ScheduleScreen.loadingIndicatorKey), findsOneWidget);
      expect(find.text(samples.santaFe.name), findsOneWidget);
      expect(find.text(samples.oilChange.name), findsNothing);

      pending.complete();
      await tester.pumpAndSettle();

      expect(find.byKey(ScheduleScreen.loadingIndicatorKey), findsNothing);
      expectSchedulesVisible([samples.oilChange]);
      expect(find.text('Every 10,000 km / 12 mo'), findsOneWidget);
      expect(find.text(samples.tireRotation.name), findsNothing);
    });

    testWidgets('rebuilding does not reload schedules', (tester) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: samples.sampleSchedules);
      await harness.pumpLoadedScreen(tester);
      expect(harness.repo.listSchedulesCalls, equals(1));
      expectSchedulesVisible([samples.oilChange]);

      await harness.pumpLoadedScreen(tester);

      expect(harness.repo.listSchedulesCalls, equals(1));
      expectSchedulesVisible([samples.oilChange]);
    });

    testWidgets('shows an empty state when the vehicle has no schedules', (tester) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: [samples.tireRotation]);
      await harness.pumpLoadedScreen(tester);

      expect(find.byKey(ScheduleScreen.emptyTextKey), findsOneWidget);
      expect(find.byType(ListTile), findsNothing);
      expect(find.byKey(ScheduleScreen.loadingIndicatorKey), findsNothing);
    });

    testWidgets('failed loading shows an error and can be retried', (tester) async {
      final harness = Harness(
        vehicle: samples.fourRunner,
        initialSchedules: samples.sampleSchedules,
      );
      final schedules = ScheduleRobot(tester);
      final pending = harness.repo.pauseNextListSchedules();
      await harness.pumpScreen(tester);

      pending.completeError(Exception('Network error'));
      await tester.pumpAndSettle();

      expect(find.byKey(ScheduleScreen.errorTextKey), findsOneWidget);
      expect(find.byKey(ScheduleScreen.loadingIndicatorKey), findsNothing);
      expect(find.byKey(ScheduleScreen.emptyTextKey), findsNothing);

      final retry = harness.repo.pauseNextListSchedules();
      await schedules.tapRetry();
      expect(find.byKey(ScheduleScreen.loadingIndicatorKey), findsOneWidget);

      retry.complete();
      await tester.pumpAndSettle();

      expect(find.byKey(ScheduleScreen.errorTextKey), findsNothing);
      expectSchedulesVisible([samples.tireRotation]);
      expect(find.text(samples.oilChange.name), findsNothing);
    });

    for (final scenario in [
      (distance: 5000, months: null, expected: 'Every 5,000 mi'),
      (distance: null, months: 6, expected: 'Every 6 mo'),
    ]) {
      testWidgets('formats a single interval as "${scenario.expected}"', (tester) async {
        final vehicle = samples.fourRunner;
        final schedule = ScheduleRecord(
          id: 'single-interval',
          vehicleId: vehicle.id,
          name: 'Inspection',
          intervalDistance: scenario.distance,
          intervalMonths: scenario.months,
          details: '',
        );
        final harness = Harness(vehicle: vehicle, initialSchedules: [schedule]);
        await harness.pumpLoadedScreen(tester);

        final card = find.byKey(ScheduleScreen.scheduleKey(schedule.id));
        expect(find.descendant(of: card, matching: find.text(scenario.expected)), findsOneWidget);
      });
    }

    testWidgets('New Schedule targets the selected vehicle and Back returns to its schedules', (
      tester,
    ) async {
      final harness = Harness(
        vehicle: samples.fourRunner,
        initialSchedules: samples.sampleSchedules,
      );
      final schedules = ScheduleRobot(tester);
      await harness.pumpLoadedScreen(tester);

      final button = schedules.findNewScheduleButton;
      expect(find.descendant(of: find.byType(AppBar), matching: button), findsOneWidget);
      expect(find.descendant(of: button, matching: find.byIcon(Icons.add)), findsOneWidget);
      expect(
        find.descendant(of: button, matching: find.byIcon(Icons.event_repeat)),
        findsOneWidget,
      );
      await schedules.tapNewSchedule();

      expect(findScheduleFormScreen, findsOneWidget);
      expect(findScheduleScreen, findsNothing);
      expect(find.text(samples.fourRunner.name), findsOneWidget);
      expect(find.text('mi'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(findScheduleFormScreen, findsNothing);
      expect(findScheduleScreen, findsOneWidget);
      expectSchedulesVisible([samples.tireRotation]);
    });

    testWidgets('Back discards schedule edits and refreshes the list', (tester) async {
      final vehicle = samples.santaFe;
      final inspection = ScheduleRecord(
        id: 'inspection',
        vehicleId: vehicle.id,
        name: 'Inspection',
        intervalDistance: 7500,
        intervalMonths: 9,
        details: 'Check brakes and tires',
      );
      final harness = Harness(vehicle: vehicle, initialSchedules: [samples.oilChange, inspection]);
      final schedules = ScheduleRobot(tester);
      final form = ScheduleFormRobot(tester);
      await harness.pumpLoadedScreen(tester);

      await schedules.tapScheduleMenuEdit(inspection.id);

      expect(findScheduleFormScreen, findsOneWidget);
      expect(findScheduleScreen, findsNothing);
      expect(find.text('Edit Schedule'), findsOneWidget);
      expect(form.saveButton.enabled, isTrue);
      expect(form.name, equals(inspection.name));
      expect(form.intervalDistance, equals('7500'));
      expect(form.intervalMonths, equals('9'));
      expect(form.details, equals(inspection.details));
      expect(find.text('km'), findsOneWidget);
      await form.enterName('Unsaved');
      harness.repo.schedules.remove(samples.oilChange.id);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(findScheduleFormScreen, findsNothing);
      expectSchedulesVisible([inspection]);
      expect(find.text(samples.oilChange.name), findsNothing);
      expect(harness.repo.schedules[inspection.id], same(inspection));
    });

    testWidgets('saving a new schedule refreshes the selected vehicle list', (tester) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: samples.sampleSchedules);
      final schedules = ScheduleRobot(tester);
      final form = ScheduleFormRobot(tester);
      await harness.pumpLoadedScreen(tester);
      await schedules.tapNewSchedule();
      await form.enterName('Inspection');
      await form.enterMonths('6');

      await form.saveForm(pump: .settle);

      expect(findScheduleFormScreen, findsNothing);
      expect(findScheduleScreen, findsOneWidget);
      final created = harness.repo.schedules.values.singleWhere((s) => s.name == 'Inspection');
      expectSchedulesVisible([samples.oilChange, created]);
      expect(find.text(samples.tireRotation.name), findsNothing);
    });

    testWidgets('a conflict after a lost response keeps the draft and refreshes the list', (
      tester,
    ) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: [samples.tireRotation]);
      await harness.pumpLoadedScreen(tester);
      await ScheduleRobot(tester).tapNewSchedule();
      final form = ScheduleFormRobot(tester);
      await form.fill(name: 'Inspection', distance: '', months: '6', details: 'Check brakes');
      final pending = harness.repo.pauseNextCreateSchedule();
      await form.saveForm();

      final id = harness.repo.createScheduleIds.single;
      final saved = ScheduleRecord(
        id: id,
        vehicleId: samples.santaFe.id,
        name: 'Inspection',
        intervalDistance: null,
        intervalMonths: 6,
        details: 'Check brakes',
      );
      harness.repo.schedules[id] = saved;
      pending.completeError(Exception('Response lost'));
      await tester.pumpAndSettle();

      await form.saveForm(pump: .settle);

      expect(findScheduleFormScreen, findsOneWidget);
      expect(find.byKey(ScheduleFormScreen.errorSnackBarKey), findsOneWidget);
      expect(
        find.text('This schedule may already be saved. Go back to check the schedule list.'),
        findsOneWidget,
      );
      expect(form.name, 'Inspection');
      expect(form.intervalMonths, '6');
      expect(form.details, 'Check brakes');
      expect(form.saveButton.enabled, isTrue);
      expect(harness.repo.createScheduleIds, [id, id]);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expectSchedulesVisible([saved]);
      expect(find.text(samples.tireRotation.name), findsNothing);
    });

    testWidgets('Delete opens confirmation and Cancel preserves the list', (tester) async {
      final inspection = ScheduleRecord(
        id: 'inspection',
        vehicleId: samples.santaFe.id,
        name: 'Inspection',
        intervalDistance: null,
        intervalMonths: 6,
        details: '',
      );
      final harness = Harness(
        vehicle: samples.santaFe,
        initialSchedules: [samples.oilChange, inspection],
      );
      final schedules = ScheduleRobot(tester);
      await harness.pumpLoadedScreen(tester);

      await schedules.tapScheduleMenuDelete(inspection.id);

      final dialog = find.byKey(DeleteConfirmationDialog.confirmationKey);
      expect(dialog, findsOneWidget);
      expect(harness.repo.schedules, hasLength(2));

      await schedules.cancelScheduleDeletion();

      expect(dialog, findsNothing);
      expectSchedulesVisible([samples.oilChange, inspection]);
      expect(harness.repo.schedules, hasLength(2));
      expect(harness.repo.listSchedulesCalls, equals(1));
    });

    testWidgets('dismissing deletion confirmation preserves the schedule without reloading', (
      tester,
    ) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: [samples.oilChange]);
      final schedules = ScheduleRobot(tester);
      await harness.pumpLoadedScreen(tester);
      await schedules.tapScheduleMenuDelete(samples.oilChange.id);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byKey(DeleteConfirmationDialog.confirmationKey), findsNothing);
      expectSchedulesVisible([samples.oilChange]);
      expect(harness.repo.schedules[samples.oilChange.id], same(samples.oilChange));
      expect(harness.repo.listSchedulesCalls, equals(1));
    });

    testWidgets('deleting the selected schedule preserves the other schedules', (tester) async {
      final inspection = ScheduleRecord(
        id: 'inspection',
        vehicleId: samples.santaFe.id,
        name: 'Inspection',
        intervalDistance: null,
        intervalMonths: 6,
        details: '',
      );
      final harness = Harness(
        vehicle: samples.santaFe,
        initialSchedules: [samples.oilChange, inspection, samples.tireRotation],
      );
      final schedules = ScheduleRobot(tester);
      final pending = harness.repo.pauseNextDeleteSchedule();
      await harness.pumpLoadedScreen(tester);
      await schedules.tapScheduleMenuDelete(inspection.id);
      await schedules.confirmScheduleDeletion(pump: .frame);

      expect(harness.repo.schedules, hasLength(3));

      pending.complete();
      await tester.pumpAndSettle();

      expect(schedules.findScheduleCard(inspection.id), findsNothing);
      expectSchedulesVisible([samples.oilChange]);
      expect(harness.repo.schedules, hasLength(2));
      expect(harness.repo.schedules[samples.oilChange.id], same(samples.oilChange));
      expect(harness.repo.schedules[samples.tireRotation.id], same(samples.tireRotation));
      expect(find.byKey(ScheduleScreen.emptyTextKey), findsNothing);
    });

    testWidgets('confirmed deletion removes the schedule and refreshes the list', (tester) async {
      final harness = Harness(vehicle: samples.santaFe, initialSchedules: [samples.oilChange]);
      await harness.pumpLoadedScreen(tester);
      final schedules = ScheduleRobot(tester);
      await schedules.tapScheduleMenuDelete(samples.oilChange.id);

      await schedules.confirmScheduleDeletion();

      expect(find.byKey(DeleteConfirmationDialog.confirmationKey), findsNothing);
      expect(findScheduleScreen, findsOneWidget);
      expect(harness.repo.schedules, isEmpty);
      expect(find.byKey(ScheduleScreen.scheduleKey(samples.oilChange.id)), findsNothing);
      expect(find.byKey(ScheduleScreen.emptyTextKey), findsOneWidget);
    });

    for (final scenario in [
      (name: 'retained', deleted: false),
      (name: 'deleted before the response fails', deleted: true),
    ]) {
      testWidgets('reloads after a deletion error when the schedule was ${scenario.name}', (
        tester,
      ) async {
        final harness = Harness(vehicle: samples.santaFe, initialSchedules: [samples.oilChange]);
        final schedules = ScheduleRobot(tester);
        final pending = harness.repo.pauseNextDeleteSchedule();
        await harness.pumpLoadedScreen(tester);
        await schedules.tapScheduleMenuDelete(samples.oilChange.id);
        await schedules.confirmScheduleDeletion(pump: .frame);

        if (scenario.deleted) {
          // Simulate the server committing deletion before losing its response.
          harness.repo.schedules.remove(samples.oilChange.id);
        }
        pending.completeError(Exception('Network error'));
        await tester.pump();

        expect(find.byKey(ScheduleScreen.deleteErrorSnackBarKey), findsOneWidget);
        await tester.pumpAndSettle();

        if (scenario.deleted) {
          expect(schedules.findScheduleCard(samples.oilChange.id), findsNothing);
          expect(find.byKey(ScheduleScreen.emptyTextKey), findsOneWidget);
        } else {
          expectSchedulesVisible([samples.oilChange]);
          expect(find.byKey(ScheduleScreen.emptyTextKey), findsNothing);
        }
      });
    }

    testWidgets('can leave while a request is pending', (tester) async {
      final harness = Harness(vehicle: samples.santaFe);
      final pending = harness.repo.pauseNextListSchedules();
      await harness.pumpScreen(tester);

      await tester.pumpWidget(const SizedBox());
      pending.complete();
      await tester.pump();

      expect(tester.takeException(), isNull);
    });
  });
}

void expectSchedulesVisible(List<ScheduleRecord> schedules) {
  for (final schedule in schedules) {
    final row = find.byKey(ScheduleScreen.scheduleKey(schedule.id));
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.text(schedule.name)), findsOneWidget);
    if (schedule.details.isNotEmpty) {
      expect(find.descendant(of: row, matching: find.text(schedule.details)), findsOneWidget);
    }
  }
}

class Harness({required final VehicleRecord vehicle, Iterable<ScheduleRecord> initialSchedules = const []}) {
  final repo = InMemoryScheduleRepo(initialSchedules: initialSchedules);

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
    testDependencies(
      scheduleRepo: repo,
      child: MaterialApp(home: ScheduleScreen(vehicle: vehicle)),
    ),
  );

  Future<void> pumpLoadedScreen(WidgetTester tester) async {
    await pumpScreen(tester);
    await tester.pumpAndSettle();
  }
}
