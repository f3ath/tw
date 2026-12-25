import 'package:app/app/app_dependencies.dart';
import 'package:app/ui/list_actions.dart';
import 'package:app/ui/list_screen.dart';
import 'package:app/ui/schedules/schedule_card.dart';
import 'package:app/ui/schedules/schedule_form_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/model.dart';

class const ScheduleScreen({super.key, required final Vehicle vehicle}) extends StatelessWidget {
  static const addButtonKey = ValueKey('schedules-add-button');
  static const loadingIndicatorKey = ValueKey('schedules-loading-indicator');
  static const errorTextKey = ValueKey('schedules-error-text');
  static const emptyTextKey = ValueKey('schedules-empty-text');
  static const deleteErrorSnackBarKey = ValueKey('schedule-delete-error-snackbar');
  static const retryButtonKey = ValueKey('schedules-retry-button');
  static ValueKey<String> scheduleKey(String id) => ValueKey('schedule-$id');

  @override
  Widget build(BuildContext context) {
    final repo = AppDependencies.read(context).scheduleRepo;
    return ListScreen<Schedule>(
      key: ValueKey(vehicle.id),
      fetch: () => repo.list(vehicle.id),
      delete: repo.delete,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.event_repeat, size: 30),
            const SizedBox(width: 10),
            Expanded(child: Text(vehicle.name, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      loadingIndicatorKey: loadingIndicatorKey,
      errorTextKey: errorTextKey,
      retryButtonKey: retryButtonKey,
      emptyTextKey: emptyTextKey,
      errorMessage: 'Error loading schedules',
      emptyMessage: 'No schedules yet',
      deleteErrorSnackBarKey: deleteErrorSnackBarKey,
      addButtonKey: addButtonKey,
      addLabel: 'New Schedule',
      addScreen: _form,
      itemBuilder: _buildCard,
    );
  }

  ScheduleFormScreen _form([Schedule? schedule]) =>
      ScheduleFormScreen(vehicle: vehicle, schedule: schedule);

  ScheduleCard _buildCard(Schedule schedule, ListActions actions) => ScheduleCard(
    key: scheduleKey(schedule.id),
    schedule: schedule,
    mileageUnit: vehicle.mileageUnit,
    onAction: (action) => switch (action) {
      .edit => actions.open(_form(schedule)),
      .delete => actions.confirmDelete(
        schedule.id,
        title: 'Delete schedule?',
        message: 'Delete "${schedule.name}"? This cannot be undone.',
      ),
    },
  );
}
