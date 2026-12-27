import 'package:app/ui/add_icon_button.dart';
import 'package:app/ui/confirm_delete_and_refresh.dart';
import 'package:app/ui/open_and_refresh.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/records.dart';
import 'package:app/app/app_dependencies.dart';
import 'package:app/app/vehicle_service.dart';
import 'package:app/app/service_repo.dart';
import 'package:app/ui/list_state_view.dart';
import 'package:app/ui/list_view_model.dart';
import 'package:app/ui/operations/operation_screen.dart';
import 'package:app/ui/services/service_card.dart';
import 'package:app/ui/services/service_form_screen.dart';

class const ServiceScreen({super.key, required final VehicleRecord vehicle})
    extends StatefulWidget {
  static const addButtonKey = ValueKey('services-add-button');
  static const loadingIndicatorKey = ValueKey('services-loading-indicator');
  static const errorTextKey = ValueKey('services-error-text');
  static const emptyTextKey = ValueKey('services-empty-text');
  static const retryButtonKey = ValueKey('services-retry-button');
  static const deleteErrorSnackBarKey = ValueKey('service-delete-error-snackbar');

  static ValueKey<String> serviceKey(String id) => ValueKey('service-$id');

  @override
  State<ServiceScreen> createState() => _ServiceScreenState();
}

class _ServiceScreenState extends State<ServiceScreen> {
  late final ServiceRepo _repo;
  late final ListViewModel<ServiceRecord> _model;

  @override
  void initState() {
    super.initState();
    _repo = AppDependencies.read(context).serviceRepo;
    _model = ListViewModel<ServiceRecord>(fetch: () => _repo.list(widget.vehicle.id));
    _model.load();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final actions = _ServiceActions(
      context: context,
      vehicle: widget.vehicle,
      delete: _repo.delete,
      reload: _model.load,
    );
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.build_outlined, size: 30),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.vehicle.name, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          AddIconButton.service(
            key: ServiceScreen.addButtonKey,
            onPressed: () => actions.openForm(),
          ),
        ],
      ),
      body: ListStateView<ServiceRecord>(
        model: _model,
        loadingIndicatorKey: ServiceScreen.loadingIndicatorKey,
        errorTextKey: ServiceScreen.errorTextKey,
        retryButtonKey: ServiceScreen.retryButtonKey,
        emptyTextKey: ServiceScreen.emptyTextKey,
        errorMessage: 'Error loading services',
        emptyMessage: 'No services yet',
        itemBuilder: (service) => _buildServiceCard(service, actions),
      ),
    );
  }

  ServiceCard _buildServiceCard(ServiceRecord service, _ServiceActions actions) => ServiceCard(
    key: ServiceScreen.serviceKey(service.id),
    service: service,
    mileageUnit: widget.vehicle.mileageUnit,
    onAction: (action) => actions.handle(action, service),
  );
}

class const _ServiceActions({
  required final BuildContext context,
  required final VehicleRecord vehicle,
  required final Future<void> Function(String) delete,
  required final Future<void> Function() reload,
}) {
  Future<void> handle(ServiceAction action, ServiceRecord service) => switch (action) {
    .operations => _openOperations(service),
    .edit => openForm(service: service),
    .delete => _deleteService(service),
  };

  Future<void> _openOperations(ServiceRecord service) => openAndRefresh<void>(
    context: context,
    builder: (_) => OperationScreen(
      vehicleService: VehicleService(vehicle: vehicle, service: service),
    ),
    refresh: reload,
  );

  Future<void> _deleteService(ServiceRecord service) => confirmDeleteAndRefresh(
    context: context,
    title: 'Delete service?',
    message: 'Delete this service? This cannot be undone.',
    delete: () => delete(service.id),
    refresh: reload,
    errorSnackBarKey: ServiceScreen.deleteErrorSnackBarKey,
  );

  Future<void> openForm({ServiceRecord? service}) => openAndRefresh<ServiceRecord>(
    context: context,
    builder: (_) => ServiceFormScreen(vehicle: vehicle, service: service),
    refresh: reload,
  );
}
