import 'package:app/app/app_dependencies.dart';
import 'package:app/app/vehicle_service.dart';
import 'package:app/ui/list_actions.dart';
import 'package:app/ui/list_screen.dart';
import 'package:app/ui/operations/operation_card.dart';
import 'package:app/ui/operations/operation_form_screen.dart';
import 'package:app/ui/operations/service_info_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/model.dart';

class const OperationScreen({super.key, required final VehicleService vehicleService})
    extends StatelessWidget {
  static const vehicleNameTextKey = ValueKey('operations-vehicle-name');
  static const loadingIndicatorKey = ValueKey('operations-loading-indicator');
  static const errorTextKey = ValueKey('operations-error-text');
  static const emptyTextKey = ValueKey('operations-empty-text');
  static const retryButtonKey = ValueKey('operations-retry-button');
  static const deleteErrorSnackBarKey = ValueKey('operation-delete-error-snackbar');
  static const addButtonKey = ValueKey('operations-add-button');

  static ValueKey<String> operationKey(String id) => ValueKey('operation-$id');

  @override
  Widget build(BuildContext context) {
    final repo = AppDependencies.read(context).operationRepo;
    return ListScreen<Operation>(
      key: ValueKey(vehicleService.service.id),
      fetch: () => repo.list(vehicleService.service.id),
      delete: repo.delete,
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.build_outlined, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .start,
                children: [
                  Text(
                    vehicleService.vehicle.name,
                    key: vehicleNameTextKey,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  ServiceInfoText(
                    service: vehicleService.service,
                    mileageUnit: vehicleService.vehicle.mileageUnit,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      loadingIndicatorKey: loadingIndicatorKey,
      errorTextKey: errorTextKey,
      retryButtonKey: retryButtonKey,
      emptyTextKey: emptyTextKey,
      errorMessage: 'Error loading operations',
      emptyMessage: 'No operations yet',
      deleteErrorSnackBarKey: deleteErrorSnackBarKey,
      addButtonKey: addButtonKey,
      addLabel: 'New Operation',
      addScreen: _form,
      itemBuilder: _buildCard,
    );
  }

  OperationFormScreen _form([Operation? operation]) =>
      OperationFormScreen(vehicleService: vehicleService, operation: operation);

  OperationCard _buildCard(Operation operation, ListActions actions) => OperationCard(
    key: operationKey(operation.id),
    operation: operation,
    onAction: (action) => switch (action) {
      .edit => actions.open(_form(operation)),
      .delete => actions.confirmDelete(
        operation.id,
        title: 'Delete operation?',
        message: 'Delete "${operation.name}"? This cannot be undone.',
      ),
    },
  );
}
