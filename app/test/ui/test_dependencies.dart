import 'package:app/app/app_dependencies.dart';
import 'package:app/testing/in_memory_user_repo.dart';
import 'package:app/testing/samples.dart' as samples;
import 'package:app/testing/stub.dart';
import 'package:material_ui/material_ui.dart';

AppDependencies testDependencies({required Widget child, InMemoryVehicleRepo? vehicleRepo}) =>
    AppDependencies(
      userRepo: InMemoryUserRepo(samples.sampleUser),
      vehicleRepo: vehicleRepo ?? InMemoryVehicleRepo(),
      child: child,
    );
