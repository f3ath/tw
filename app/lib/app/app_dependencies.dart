import 'package:app/app/sample_garage_service.dart';
import 'package:app/app/user_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:app/data/open_web_link.dart';
import 'package:material_ui/material_ui.dart';

class const AppDependencies({
  super.key,
  required super.child,
  required final UserRepo userRepo,
  required final VehicleRepo vehicleRepo,
  final Future<bool> Function(Uri) openLink = openWebLink,
}) extends InheritedWidget {
  SampleGarageService get sampleGarageService => SampleGarageService(vehicleRepo: vehicleRepo);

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
