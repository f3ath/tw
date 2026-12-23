import 'package:material_ui/material_ui.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:app/app/schedule_repo.dart';
import 'package:app/app/service_repo.dart';
import 'package:app/app/operation_repo.dart';

class const AppDependencies({
  super.key,
  required super.child,
  required final VehicleRepo vehicleRepo,
  required final ScheduleRepo scheduleRepo,
  required final ServiceRepo serviceRepo,
  required final OperationRepo operationRepo,
}) extends InheritedWidget {
  static AppDependencies read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppDependencies>();
    if (scope == null) {
      throw FlutterError('AppDependencies must be placed above the Navigator.');
    }
    return scope;
  }

  @override
  bool updateShouldNotify(AppDependencies oldWidget) => false;
}
