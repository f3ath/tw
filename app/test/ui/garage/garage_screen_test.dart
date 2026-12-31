import 'package:app/testing/samples.dart' as samples;
import 'package:app/testing/stub.dart' as stub;
import 'package:app/ui/delete_confirmation_dialog.dart';
import 'package:app/ui/garage/garage_screen.dart';
import 'package:app/ui/garage/vehicle_form_screen.dart';
import 'package:app/ui/services/service_screen.dart';
import 'package:app/ui/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';

import '../../robots.dart';
import '../test_dependencies.dart';

void main() {
  group('GarageScreen', () {
    testWidgets('long details can scroll clear of Add Vehicle on a narrow screen', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final vehicle = VehicleRecord(
        'vehicle-id',
        name: 'Civic',
        manufactureDate: CalendarDate(2008),
        mileageUnit: .mi,
        details: '- Inspect tires\n' * 30,
      );
      await Harness(initialVehicles: [vehicle]).pumpLoadedScreen(tester, userName: 'Sam');
      final garage = GarageRobot(tester);
      expect(garage.findVehicleNewServiceButton(vehicle.id).hitTestable(), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pumpAndSettle();

      final card = garage.findVehicleCard(vehicle.id);
      final addVehicle = garage.findNewVehicleButton;
      expect(tester.getRect(card).bottom, lessThan(tester.getRect(addVehicle).top));
    });

    testWidgets('shows vehicle age using the injected clock', (tester) async {
      final vehicle = VehicleRecord(
        'vehicle-id',
        name: 'Civic',
        manufactureDate: CalendarDate(2008, 10, 15),
        mileageUnit: .mi,
      );

      await Harness(initialVehicles: [vehicle]).pumpLoadedScreen(tester);

      expect(find.text('1 yr 0 mon old'), findsOneWidget);
    });

    testWidgets('shows overdue and due-soon schedules above the matching vehicle details', (
      tester,
    ) async {
      final vehicle = VehicleRecord(
        'vehicle-id',
        name: 'Civic',
        manufactureDate: CalendarDate(2008),
        mileageUnit: .km,
        details: '## Engine',
        odometer: Odometer(date: CalendarDate(2009, 10, 14), value: 20000), //TODO: remove
      );
      final harness = harness2(vehicle);
      harness.scheduleRepo.schedules.addAll({
        'brakes': dueTomorrow('brakes', vehicle, 'Brakes', details: 'Check the pads'),
        'oil': ScheduleRecord(
          id: 'oil',
          vehicleId: vehicle.id,
          name: 'Oil change',
          intervalDistance: 5000,
          intervalMonths: null,
          details: 'Replace the filter',
          nextDue: (date: null, odometer: 19800),
        ),
      });
      harness.serviceRepo.services.addAll({
        'service-id': ServiceRecord(
          'service-id',
          vehicleId: vehicle.id,
          date: CalendarDate(2009, 10, 14),
          details: '',
          odometer: 20000,
        ),
      });

      await harness.pumpLoadedScreen(tester);

      final garage = GarageRobot(tester);
      final card = garage.findVehicleCard(vehicle.id);
      final overdue = expectScheduleAlert(
        tester,
        'Oil change',
        card: card,
        tooltip: 'overdue by 200 km',
        overdue: true,
      );
      final soon = expectScheduleAlert(
        tester,
        'Brakes',
        card: card,
        tooltip: 'due in 1 day',
        overdue: false,
      );
      final details = find.descendant(of: card, matching: find.text('Engine', findRichText: true));
      final logService = garage.findVehicleNewServiceButton(vehicle.id);

      void expectAbove(Finder upper, Finder lower) {
        expect(tester.getRect(upper).bottom, lessThanOrEqualTo(tester.getRect(lower).top));
      }

      expectAbove(logService, overdue);
      expectAbove(overdue, soon);
      expectAbove(soon, details);
      expect(find.text('Check the pads'), findsNothing);
      expect(find.text('Replace the filter'), findsNothing);
    });

    testWidgets('displays the user name and updates it on rebuild', (WidgetTester tester) async {
      final harness = Harness();
      await harness.pumpLoadedScreen(tester, userName: 'First');

      expectUserName(tester, 'First');

      await harness.pumpLoadedScreen(tester, userName: 'Second');

      expectUserName(tester, 'Second');
    });

    group('Loading', () {
      testWidgets('shows an empty state when no vehicles exist', (WidgetTester tester) async {
        final harness = Harness(initialVehicles: []);
        final completer = harness.repo.pauseNextListVehicles();
        await harness.pumpScreen(tester);

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsOne);

        completer.complete();
        await tester.pumpAndSettle();

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsOne);
      });

      testWidgets('waits for schedules before showing the vehicles', (tester) async {
        final harness = Harness();
        final completer = harness.scheduleRepo.pauseNextListSchedules();
        await harness.pumpScreen(tester);
        await tester.pump();

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsOne);

        completer.complete();
        await tester.pumpAndSettle();

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsNothing);
        expectVehiclesVisible([samples.santaFe, samples.fourRunner]);
      });

      testWidgets('a schedule failure shows the Garage error and Retry reloads everything', (
        tester,
      ) async {
        final harness = Harness();
        final pending = harness.scheduleRepo.pauseNextListSchedules();
        await harness.pumpScreen(tester);
        await tester.pump();
        pending.completeError(Exception('Schedule request failed'));
        await tester.pumpAndSettle();

        expect(find.byKey(GarageScreen.errorTextKey), findsOneWidget);
        expect(find.text(samples.fourRunner.name), findsNothing);

        harness.repo.vehicles.remove(samples.fourRunner.id);
        harness.scheduleRepo.schedules['oil'] = dueTomorrow('oil', samples.santaFe, 'Oil change');
        await GarageRobot(tester).tapRetry(pump: .settle);

        expectVehiclesVisible([samples.santaFe]);
        expect(find.text(samples.fourRunner.name), findsNothing);
        expect(find.text('Oil change'), findsOneWidget);
      });

      testWidgets('failed loading can be retried', (WidgetTester tester) async {
        final harness = Harness();
        var completer = harness.repo.pauseNextListVehicles();
        await harness.pumpScreen(tester);

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsOne);

        completer.completeError(Exception('Network error'));
        await tester.pumpAndSettle();

        expect(find.byKey(GarageScreen.errorTextKey), findsOneWidget);

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsNothing);

        completer = harness.repo.pauseNextListVehicles();
        await GarageRobot(tester).tapRetry();

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsOne);

        completer.complete();
        await tester.pumpAndSettle();

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsNothing);
        expectVehiclesVisible([samples.santaFe, samples.fourRunner]);
      });

      testWidgets('rebuilding does not reload vehicles', (WidgetTester tester) async {
        final harness = Harness();
        await harness.pumpLoadedScreen(tester, userName: 'First');

        expect(harness.repo.listVehiclesCalls, equals(1));
        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsNothing);
        expectVehiclesVisible([samples.santaFe, samples.fourRunner]);

        await harness.pumpLoadedScreen(tester, userName: 'Second');

        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsNothing);
        expectVehiclesVisible([samples.santaFe, samples.fourRunner]);
        expect(harness.repo.listVehiclesCalls, equals(1));
      });
    });

    group('Add a Vehicle', () {
      testWidgets('Back discards the vehicle draft and refreshes Garage', (tester) async {
        final harness = Harness(initialVehicles: []);
        await harness.pumpLoadedScreen(tester);
        await GarageRobot(tester).tapNewVehicle();
        await VehicleFormRobot(tester).enterName('Unsaved');

        harness.repo.vehicles[samples.santaFe.id] = samples.santaFe;
        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(findVehicleFormScreen, findsNothing);
        expectVehiclesVisible([samples.santaFe]);
        expect(harness.repo.createVehicleIds, isEmpty);
      });

      testWidgets('saving a new vehicle refreshes the garage', (WidgetTester tester) async {
        final harness = Harness();
        await harness.pumpLoadedScreen(tester);

        final garage = GarageRobot(tester);
        final form = VehicleFormRobot(tester);
        await garage.tapNewVehicle();
        await form.enterName('New Car');
        await form.selectMileageUnit('km');
        await form.selectDayAndConfirm('2');
        await form.saveForm(pump: .settle);

        expect(findGarageScreen, findsOne);
        expect(findVehicleFormScreen, findsNothing);
        expect(find.byKey(GarageScreen.loadingIndicatorKey), findsNothing);
        expect(find.byKey(GarageScreen.emptyTextKey), findsNothing);
        expectVehiclesVisible([samples.santaFe, samples.fourRunner]);
        expect(find.text('New Car'), findsOne);
      });

      testWidgets('a conflict after a lost response keeps the draft and refreshes the garage', (
        tester,
      ) async {
        final harness = Harness(initialVehicles: []);
        await harness.pumpLoadedScreen(tester);
        await GarageRobot(tester).tapNewVehicle();
        final form = VehicleFormRobot(tester);
        await form.enterName('New Car');
        await form.selectDayAndConfirm('2');
        final pending = harness.repo.pauseNextCreateVehicle();
        await form.saveForm();

        final id = harness.repo.createVehicleIds.single;
        final saved = VehicleRecord(
          id,
          name: 'New Car',
          manufactureDate: CalendarDate(2009, 10, 2),
          mileageUnit: .mi,
        );
        harness.repo.vehicles[id] = saved;
        pending.completeError(Exception('Response lost'));
        await tester.pumpAndSettle();

        await form.saveForm(pump: .settle);

        expect(findVehicleFormScreen, findsOneWidget);
        expect(find.byKey(VehicleFormScreen.errorSnackBarKey), findsOneWidget);
        expect(
          find.text('This vehicle ID already exists. Go back to check the garage.'),
          findsOneWidget,
        );
        expect(form.name, 'New Car');
        expect(form.saveButton.enabled, isTrue);
        expect(harness.repo.createVehicleIds, [id, id]);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expectVehiclesVisible([saved]);
      });
    });

    group('Edit a Vehicle', () {
      testWidgets('saving edits updates the vehicle in the garage', (WidgetTester tester) async {
        final harness = Harness();
        final vehicle = harness.repo.vehicles.values.first;
        await harness.pumpLoadedScreen(tester);

        final garage = GarageRobot(tester);
        final form = VehicleFormRobot(tester);
        await garage.tapVehicleMenuEdit(vehicle.id);

        expect(findGarageScreen, findsNothing);
        expect(findVehicleFormScreen, findsOne);

        await form.enterName('New Name');
        await form.enterDetails('- Winter tires');
        await form.selectDayAndConfirm('13');
        await form.saveForm(pump: .settle);

        expect(findGarageScreen, findsOne);
        expect(findVehicleFormScreen, findsNothing);
        expect(find.text(vehicle.name), findsNothing);
        expect(find.text('New Name'), findsOne);
        expect(find.text('Winter tires', findRichText: true), findsOneWidget);
      });
    });

    group('Manage schedules', () {
      testWidgets('returning from the selected vehicle schedules refreshes its due alerts', (
        WidgetTester tester,
      ) async {
        final harness = Harness();
        final garage = GarageRobot(tester);
        final vehicle = samples.fourRunner;
        final rotation = samples.tireRotation;
        harness.scheduleRepo.schedules.addAll({
          samples.oilChange.id: samples.oilChange,
          rotation.id: dueTomorrow(rotation.id, vehicle, rotation.name),
        });
        await harness.pumpLoadedScreen(tester);
        expect(find.text(samples.tireRotation.name), findsOneWidget);

        await garage.tapVehicleMenuSchedules(vehicle.id);

        expect(findScheduleScreen, findsOneWidget);
        expect(findGarageScreen, findsNothing);
        expect(find.text(vehicle.name), findsOneWidget);
        expect(find.byIcon(Icons.event_repeat), findsWidgets);
        expect(find.byType(ListView), findsOneWidget);
        expect(find.text(samples.tireRotation.name), findsOneWidget);
        expect(find.text(samples.oilChange.name), findsNothing);

        harness.scheduleRepo.schedules[rotation.id] = dueTomorrow(
          rotation.id,
          vehicle,
          'Rotate and balance',
        );
        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(findScheduleScreen, findsNothing);
        expect(findGarageScreen, findsOneWidget);
        expectVehiclesVisible([samples.santaFe, samples.fourRunner]);
        expect(find.text(samples.tireRotation.name), findsNothing);
        expect(find.text('Rotate and balance'), findsOneWidget);
      });
    });

    group('Manage services', () {
      testWidgets('Back is blocked during deletion and available during the history reload', (
        tester,
      ) async {
        final harness = Harness();
        final service = samples.santaFeOilService;
        harness.serviceRepo.services[service.id] = service;
        await harness.pumpLoadedScreen(tester);
        await GarageRobot(tester).tapVehicleMenuServices(service.vehicleId);
        final services = ServiceRobot(tester);
        await services.tapServiceMenuDelete(service.id);
        final deletion = harness.serviceRepo.pauseNextDeleteService();
        await services.confirmServiceDeletion(pump: .frame);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(services.findDeleteConfirmation, findsOneWidget);
        expect(findGarageScreen, findsNothing);

        final reload = harness.serviceRepo.pauseNextListServices();
        deletion.complete();
        // Finish the dialog transition without settling the pending list spinner.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(services.findDeleteConfirmation, findsNothing);
        expect(find.byKey(ServiceScreen.loadingIndicatorKey), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(findGarageScreen, findsOneWidget);
        reload.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('editing a service refreshes the odometer used by due schedules', (tester) async {
        final date = CalendarDate(2009, 10, 14);
        VehicleRecord vehicleWithReading(int value) => VehicleRecord(
          'vehicle-id',
          name: 'Civic',
          manufactureDate: CalendarDate(2008),
          mileageUnit: .km,
          odometer: Odometer(date: date, value: value),
        );
        final vehicle = vehicleWithReading(20000);
        final harness = Harness(initialVehicles: [vehicle]);
        final service = ServiceRecord(
          'service-id',
          vehicleId: vehicle.id,
          date: date,
          odometer: 20000,
          details: '',
        );
        harness.serviceRepo.services[service.id] = service;
        harness.scheduleRepo.schedules['oil'] = ScheduleRecord(
          id: 'oil',
          vehicleId: vehicle.id,
          name: 'Oil change',
          intervalDistance: 5000,
          intervalMonths: null,
          details: '',
          nextDue: (date: null, odometer: 20200),
        );

        await harness.pumpLoadedScreen(tester);
        final card = GarageRobot(tester).findVehicleCard(vehicle.id);
        const dueTooltip = 'due in 200 km';
        expectScheduleAlert(tester, 'Oil change', card: card, tooltip: dueTooltip, overdue: false);

        await GarageRobot(tester).tapVehicleMenuServices(vehicle.id);
        await ServiceRobot(tester).tapServiceMenuEdit(service.id);
        final form = ServiceFormRobot(tester);
        await form.enterOdometer('20300');
        await form.saveForm(pump: .settle);
        harness.repo.vehicles[vehicle.id] = vehicleWithReading(20300);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byTooltip(dueTooltip), findsNothing);
        expectScheduleAlert(
          tester,
          'Oil change',
          card: card,
          tooltip: 'overdue by 100 km',
          overdue: true,
        );
      });

      for (final service in samples.sampleServices) {
        testWidgets('returning from ${service.vehicleId} services shows the updated vehicle', (
          tester,
        ) async {
          final harness = Harness();
          final garage = GarageRobot(tester);
          final services = ServiceRobot(tester);
          final vehicle = harness.repo.vehicles[service.vehicleId]!;
          harness.serviceRepo.services.addAll({
            for (final sample in samples.sampleServices) sample.id: sample,
          });
          await harness.pumpLoadedScreen(tester);

          await garage.tapVehicleMenuServices(vehicle.id);

          expect(findServiceScreen, findsOneWidget);
          expect(findGarageScreen, findsNothing);
          expect(find.text(vehicle.name), findsOneWidget);
          expect(find.byIcon(Icons.build_outlined), findsWidgets);
          expect(services.findServiceCard(service.id), findsOneWidget);
          for (final other in samples.sampleServices.where((s) => s.vehicleId != vehicle.id)) {
            expect(services.findServiceCard(other.id), findsNothing);
          }
          await harness.repo.updateVehicle(
            vehicle.id,
            name: 'Renamed vehicle',
            manufactureDate: vehicle.manufactureDate,
          );

          await tester.pageBack();
          await tester.pumpAndSettle();

          expect(findServiceScreen, findsNothing);
          expect(findGarageScreen, findsOneWidget);
          expectVehiclesVisible(harness.repo.vehicles.values);
        });
      }
    });

    group('New Service shortcut', () {
      for (final vehicle in samples.sampleVehicles) {
        testWidgets('opens the ${vehicle.name} form and Back reloads the garage', (tester) async {
          final harness = Harness();
          final garage = GarageRobot(tester);
          final form = ServiceFormRobot(tester);
          await harness.pumpLoadedScreen(tester);

          await garage.tapVehicleNewService(vehicle.id);

          expect(findServiceFormScreen, findsOneWidget);
          expect(findGarageScreen, findsNothing);
          expect(findServiceScreen, findsNothing);
          expect(find.text(vehicle.name), findsOneWidget);
          expect(form.mileageUnitLabel, equals(vehicle.mileageUnit.name));
          expect(form.selectedDate, equals(CalendarDate.today(now: harness.now)));
          expect(form.odometer, isEmpty);
          await form.enterOdometer('12345');
          harness.scheduleRepo.schedules['oil'] = dueTomorrow('oil', vehicle, 'Oil change');

          await tester.pageBack();
          await tester.pumpAndSettle();

          expect(findServiceFormScreen, findsNothing);
          expect(findGarageScreen, findsOneWidget);
          expectVehiclesVisible(samples.sampleVehicles);
          expect(find.text('Oil change'), findsOneWidget);
          expect(harness.serviceRepo.services, isEmpty);
        });

        testWidgets('saves a new service for ${vehicle.name} and opens its operations', (
          tester,
        ) async {
          final harness = Harness();
          final garage = GarageRobot(tester);
          final form = ServiceFormRobot(tester);
          final services = ServiceRobot(tester);
          final operations = OperationRobot(tester);
          await harness.pumpLoadedScreen(tester);
          await garage.tapVehicleNewService(vehicle.id);
          await form.enterOdometer('12345');
          await form.enterDetails('  Shortcut service  ');

          await form.saveForm(pump: .settle);

          expect(findServiceFormScreen, findsNothing);
          expect(findGarageScreen, findsNothing);
          expect(findOperationScreen, findsOneWidget);
          final created = harness.serviceRepo.services.values.single;
          expect(created.vehicleId, equals(vehicle.id));
          expect(created.date, equals(CalendarDate.today(now: harness.now)));
          expect(created.odometer, equals(12345));
          expect(created.details, equals('Shortcut service'));
          expect(operations.selectedService, same(created));
          expect(operations.vehicleNameText.data, equals(vehicle.name));
          harness.scheduleRepo.schedules['oil'] = dueTomorrow('oil', vehicle, 'Oil change');

          await tester.pageBack();
          await tester.pumpAndSettle();

          expect(findOperationScreen, findsNothing);
          expect(findServiceFormScreen, findsNothing);
          expect(findGarageScreen, findsOneWidget);
          expectVehiclesVisible(samples.sampleVehicles);
          expect(find.text('Oil change'), findsOneWidget);

          await garage.tapVehicleMenuServices(vehicle.id);

          expect(findServiceScreen, findsOneWidget);
          expect(services.findServiceCard(created.id), findsOneWidget);
          expect(find.text('Shortcut service'), findsOneWidget);
        });
      }

      testWidgets('failed shortcut save stays on the form and retry opens operations', (
        tester,
      ) async {
        final harness = Harness();
        final garage = GarageRobot(tester);
        final form = ServiceFormRobot(tester);
        final operations = OperationRobot(tester);
        await harness.pumpLoadedScreen(tester);
        await garage.tapVehicleNewService(samples.fourRunner.id);
        await form.enterOdometer('42');
        final pending = harness.serviceRepo.pauseNextCreateService();

        await form.saveForm();

        expect(findServiceFormScreen, findsOneWidget);
        expect(findOperationScreen, findsNothing);
        pending.completeError(Exception('Network error'));
        await tester.pumpAndSettle();

        expect(form.findSaveError, findsOneWidget);
        expect(findServiceFormScreen, findsOneWidget);
        expect(findOperationScreen, findsNothing);

        await form.saveForm(pump: .settle);

        expect(findServiceFormScreen, findsNothing);
        expect(findOperationScreen, findsOneWidget);
        expect(operations.selectedService, same(harness.serviceRepo.services.values.single));
        expect(operations.vehicleNameText.data, equals(samples.fourRunner.name));
      });
    });

    testWidgets('a service shortcut conflict can open fresh history without losing the draft', (
      tester,
    ) async {
      final harness = Harness();
      final vehicle = samples.fourRunner;
      final form = ServiceFormRobot(tester);
      await harness.pumpLoadedScreen(tester);
      await GarageRobot(tester).tapVehicleNewService(vehicle.id);
      await form.enterOdometer('42');
      final pending = harness.serviceRepo.pauseNextCreateService();
      await form.saveForm();

      final id = harness.serviceRepo.createServiceIds.single;
      harness.serviceRepo.services[id] = ServiceRecord(
        id,
        vehicleId: vehicle.id,
        date: CalendarDate.today(now: harness.now),
        odometer: 42,
        details: 'Saved service',
      );
      pending.completeError(Exception('Response lost'));
      await tester.pumpAndSettle();
      await form.saveForm(pump: .settle);

      expect(findServiceFormScreen, findsOneWidget);
      expect(findOperationScreen, findsNothing);
      expect(harness.serviceRepo.createServiceIds, [id, id]);

      final retry = harness.serviceRepo.pauseNextCreateService();
      await form.saveForm();
      await tester.tap(find.text('View history'));
      await tester.pumpAndSettle();
      expect(findServiceFormScreen, findsOneWidget);

      retry.complete();
      await tester.pumpAndSettle();
      await tester.tap(find.text('View history'));
      await tester.pumpAndSettle();

      expect(findServiceScreen, findsOneWidget);
      expect(ServiceRobot(tester).findServiceCard(id), findsOneWidget);

      await ServiceRobot(tester).tapServiceMenuEdit(id);
      await form.enterOdometer('20300');
      await form.saveForm(pump: .settle);
      expect(harness.serviceRepo.services[id]!.odometer, 20300);
      harness.scheduleRepo.schedules['oil'] = dueTomorrow('oil', vehicle, 'Oil change');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(findServiceFormScreen, findsOneWidget);
      expect(form.odometer, '42');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(findGarageScreen, findsOneWidget);
      expect(find.text('Oil change'), findsOneWidget);
      expect(findOperationScreen, findsNothing);
    });

    group('Delete a Vehicle', () {
      testWidgets('cancelling deletion preserves the vehicle', (WidgetTester tester) async {
        final garage = GarageRobot(tester);
        final harness = Harness();
        final vehicle = harness.repo.vehicles.values.first;
        await harness.pumpLoadedScreen(tester);
        await garage.tapVehicleMenuDelete(vehicle.id);
        await garage.cancelVehicleDeletion();

        expect(harness.repo.vehicles.containsKey(vehicle.id), isTrue);
        expect(garage.findVehicleCard(vehicle.id), findsOneWidget);
        expect(find.byKey(DeleteConfirmationDialog.confirmationKey), findsNothing);
      });

      testWidgets('confirming deletion removes the vehicle and refreshes the list', (
        WidgetTester tester,
      ) async {
        final garage = GarageRobot(tester);
        final harness = Harness();
        final vehicle = harness.repo.vehicles.values.first;
        await harness.pumpLoadedScreen(tester);

        expect(garage.findVehicleCard(vehicle.id), findsOneWidget);

        await garage.tapVehicleMenuDelete(vehicle.id);
        await garage.confirmVehicleDeletion();

        expect(harness.repo.vehicles.containsKey(vehicle.id), isFalse);
        expect(garage.findVehicleCard(vehicle.id), findsNothing);
        expect(find.byKey(DeleteConfirmationDialog.confirmationKey), findsNothing);
      });

      testWidgets('failed deletion shows feedback and preserves the vehicle', (
        WidgetTester tester,
      ) async {
        final garage = GarageRobot(tester);
        final harness = Harness();
        final vehicle = harness.repo.vehicles.values.first;
        final completer = harness.repo.pauseNextDeleteVehicle();
        await harness.pumpScreen(tester);
        await tester.pumpAndSettle();
        await garage.tapVehicleMenuDelete(vehicle.id);
        await garage.confirmVehicleDeletion(pump: .none);
        completer.completeError(Exception('Network error'));
        await tester.pump();

        expect(find.byKey(GarageScreen.deleteErrorSnackBarKey), findsOneWidget);

        await tester.pumpAndSettle();

        expect(harness.repo.vehicles.containsKey(vehicle.id), isTrue);
      });
    });
  });
}

Harness harness2(VehicleRecord vehicle) => Harness(initialVehicles: [vehicle, samples.santaFe]);

ScheduleRecord dueTomorrow(String id, VehicleRecord vehicle, String name, {String details = ''}) =>
    ScheduleRecord(
      id: id,
      vehicleId: vehicle.id,
      name: name,
      intervalDistance: null,
      intervalMonths: 6,
      details: details,
      nextDue: (date: CalendarDate(2009, 10, 16), odometer: null),
    );

Finder expectScheduleAlert(
  WidgetTester tester,
  String name, {
  required Finder card,
  required String tooltip,
  required bool overdue,
}) {
  final cardTooltip = find.descendant(of: card, matching: find.byTooltip(tooltip));
  final text = find.descendant(of: cardTooltip, matching: find.text(name));
  expect(text, findsOneWidget);

  final colors = Theme.of(tester.element(text)).colorScheme;
  final status = AppColors.scheduleStatus(colors, overdue: overdue);
  expect(tester.widget<Text>(text).style?.color, status.label);
  return cardTooltip;
}

void expectUserName(WidgetTester tester, String name) =>
    expect(GarageRobot(tester).userNameText.data, equals(name));

void expectVehiclesVisible(Iterable<VehicleRecord> vehicles) {
  for (final vehicle in vehicles) {
    final card = find.byKey(GarageScreen.vehicleCardKey(vehicle.id));
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(vehicle.name)), findsOneWidget);
  }
}

class Harness({Iterable<VehicleRecord>? initialVehicles}) {
  final repo = stub.InMemoryVehicleRepo(
    initialVehicles: initialVehicles ?? [samples.santaFe, samples.fourRunner],
  );
  final scheduleRepo = stub.InMemoryScheduleRepo();
  final serviceRepo = stub.InMemoryServiceRepo();
  final operationRepo = stub.InMemoryOperationRepo();
  DateTime now() => DateTime(2009, 10, 15);

  Future<void> pumpLoadedScreen(WidgetTester tester, {String userName = 'John Doe'}) async {
    await pumpScreen(tester, userName: userName);
    await tester.pumpAndSettle();
  }

  Future<void> pumpScreen(WidgetTester tester, {String userName = 'John Doe'}) async {
    await tester.pumpWidget(
      testDependencies(
        vehicleRepo: repo,
        scheduleRepo: scheduleRepo,
        serviceRepo: serviceRepo,
        operationRepo: operationRepo,
        child: MaterialApp(
          home: GarageScreen(onLogout: () async {}, userName: userName, now: now),
        ),
      ),
    );
  }
}
