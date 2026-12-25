import 'package:app/app/app_dependencies.dart';
import 'package:app/app/vehicle_service.dart';
import 'package:app/ui/list_actions.dart';
import 'package:app/ui/list_screen.dart';
import 'package:app/ui/operations/operation_screen.dart';
import 'package:app/ui/services/service_card.dart';
import 'package:app/ui/services/service_form_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/model.dart';

class const ServiceScreen({super.key, required final Vehicle vehicle}) extends StatelessWidget {
  static const addButtonKey = ValueKey('services-add-button');
  static const loadingIndicatorKey = ValueKey('services-loading-indicator');
  static const errorTextKey = ValueKey('services-error-text');
  static const emptyTextKey = ValueKey('services-empty-text');
  static const retryButtonKey = ValueKey('services-retry-button');
  static const deleteErrorSnackBarKey = ValueKey('service-delete-error-snackbar');

  static ValueKey<String> serviceKey(String id) => ValueKey('service-$id');

  @override
  Widget build(BuildContext context) {
    final repo = AppDependencies.read(context).serviceRepo;
    return ListScreen<Service>(
      key: ValueKey(vehicle.id),
      fetch: () => repo.list(vehicle.id),
      delete: repo.delete,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.build_outlined, size: 30),
            const SizedBox(width: 10),
            Expanded(child: Text(vehicle.name, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      loadingIndicatorKey: loadingIndicatorKey,
      errorTextKey: errorTextKey,
      retryButtonKey: retryButtonKey,
      emptyTextKey: emptyTextKey,
      errorMessage: 'Error loading services',
      emptyMessage: 'No services yet',
      deleteErrorSnackBarKey: deleteErrorSnackBarKey,
      addButtonKey: addButtonKey,
      addLabel: 'Log Service',
      addScreen: _form,
      itemBuilder: _buildCard,
    );
  }

  ServiceFormScreen _form([Service? service]) =>
      ServiceFormScreen(vehicle: vehicle, service: service);

  ServiceCard _buildCard(Service service, ListActions actions) => ServiceCard(
    key: serviceKey(service.id),
    service: service,
    mileageUnit: vehicle.mileageUnit,
    onAction: (action) => switch (action) {
      .operations => actions.open(
        OperationScreen(
          vehicleService: VehicleService(vehicle: vehicle, service: service),
        ),
      ),
      .edit => actions.open(_form(service)),
      .delete => actions.confirmDelete(
        service.id,
        title: 'Delete service?',
        message: 'Delete this service? This cannot be undone.',
      ),
    },
  );
}
