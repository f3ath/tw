import 'package:app/app/app_dependencies.dart';
import 'package:app/app/vehicle_service.dart';
import 'package:app/ui/garage/logout_confirmation_dialog.dart';
import 'package:app/ui/garage/vehicle_card.dart';
import 'package:app/ui/garage/vehicle_form_screen.dart';
import 'package:app/ui/list_actions.dart';
import 'package:app/ui/list_screen.dart';
import 'package:app/ui/operations/operation_screen.dart';
import 'package:app/ui/schedules/schedule_screen.dart';
import 'package:app/ui/services/service_form_screen.dart';
import 'package:app/ui/services/service_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';

class const GarageScreen({
  super.key,
  required final Future<void> Function() onLogout,
  required final String userName,

  /// Called once if the first successful load is empty.
  final Future<void> Function(BuildContext)? onEmptyGarage,
  final Now now = DateTime.now,
}) extends StatelessWidget {
  static ValueKey<String> vehicleCardKey(String vehicleId) => ValueKey('vehicle-$vehicleId');

  static const userNameTextKey = ValueKey('user-name-text');
  static const logoutButtonKey = ValueKey('logout-button');
  static const loadingIndicatorKey = ValueKey('garage-loading-indicator');
  static const errorTextKey = ValueKey('garage-error-text');
  static const emptyTextKey = ValueKey('garage-empty-text');
  static const deleteErrorSnackBarKey = ValueKey('garage-delete-error-snackbar');
  static const retryButtonKey = ValueKey('retry-button');
  static const addButtonKey = ValueKey('add-button');

  static const _addVehicleButtonHeight = 56.0; // Material 3 extended FAB default.

  // Let the last card scroll above Add Vehicle with the same gap above and below the button.
  static const _addVehicleClearance = _addVehicleButtonHeight + 2 * kFloatingActionButtonMargin;

  @override
  Widget build(BuildContext context) {
    final repo = AppDependencies.read(context).vehicleRepo;
    return ListScreen<Vehicle>(
      fetch: repo.list,
      delete: repo.delete,
      appBar: AppBar(
        title: Row(
          children: [Icon(Icons.garage_outlined, size: 30), SizedBox(width: 10), Text('Garage')],
        ),
        actions: [
          Text(userName, key: userNameTextKey, maxLines: 1, overflow: TextOverflow.ellipsis),
          IconButton(
            key: logoutButtonKey,
            onPressed: () => _confirmLogout(context),
            icon: Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + _addVehicleClearance),
      loadingIndicatorKey: loadingIndicatorKey,
      errorTextKey: errorTextKey,
      retryButtonKey: retryButtonKey,
      emptyTextKey: emptyTextKey,
      errorMessage: 'Error loading vehicles',
      emptyMessage: 'No vehicles yet',
      errorMainAxisSize: .max,
      onInitiallyEmpty: onEmptyGarage,
      deleteErrorSnackBarKey: deleteErrorSnackBarKey,
      addButtonKey: addButtonKey,
      addLabel: 'Add Vehicle',
      addScreen: _form,
      itemBuilder: _buildCard,
    );
  }

  VehicleFormScreen _form([Vehicle? vehicle]) => VehicleFormScreen(now: now, vehicle: vehicle);

  VehicleCard _buildCard(Vehicle vehicle, ListActions actions) => VehicleCard(
    key: vehicleCardKey(vehicle.id),
    vehicle: vehicle,
    asOf: CalendarDate.today(now: now),
    onAction: (action) => switch (action) {
      .services => actions.open(ServiceScreen(vehicle: vehicle)),
      .schedules => actions.open(ScheduleScreen(vehicle: vehicle)),
      .newService => _openServiceForm(actions, vehicle),
      .edit => actions.open(_form(vehicle)),
      .delete => actions.confirmDelete(
        vehicle.id,
        title: 'Delete vehicle?',
        message: 'Delete "${vehicle.name}"? This cannot be undone.',
      ),
    },
  );

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const LogoutConfirmationDialog(),
    );
    if (confirmed == true && context.mounted) await onLogout();
  }

  Future<void> _openServiceForm(ListActions actions, Vehicle vehicle) async {
    final context = actions.context;
    final service = await Navigator.of(context).push<Service>(
      MaterialPageRoute(
        builder: (_) => ServiceFormScreen(
          vehicle: vehicle,
          now: now,
          onViewHistory: () => actions.open(ServiceScreen(vehicle: vehicle)),
        ),
      ),
    );
    if (!context.mounted) return;
    if (service == null) return actions.reload();
    await actions.open(
      OperationScreen(
        vehicleService: VehicleService(vehicle: vehicle, service: service),
      ),
    );
  }
}
