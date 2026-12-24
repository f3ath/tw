import 'package:material_ui/material_ui.dart';
import 'package:app/app/sample_garage_service.dart';
import 'package:app/app/user_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:app/app/schedule_repo.dart';
import 'package:app/app/service_repo.dart';
import 'package:app/app/operation_repo.dart';
import 'package:app/data/open_web_link.dart';

class const AppDependencies({
  super.key,
  required super.child,
  required final UserRepo userRepo,
  required final VehicleRepo vehicleRepo,
  required final ScheduleRepo scheduleRepo,
  required final ServiceRepo serviceRepo,
  required final OperationRepo operationRepo,
  final Future<bool> Function(Uri) openLink = openWebLink,
}) extends InheritedWidget {
  SampleGarageService get sampleGarageService => SampleGarageService(
    vehicleRepo: vehicleRepo,
    scheduleRepo: scheduleRepo,
    serviceRepo: serviceRepo,
    operationRepo: operationRepo,
  );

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
