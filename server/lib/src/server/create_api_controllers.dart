import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';
import 'package:server/src/auth/oauth/oauth.dart';
import 'package:server/src/auth/sessions_controller.dart';
import 'package:server/src/auth/sessions_dao.dart';
import 'package:server/src/db/connection_from_config.dart';
import 'package:server/src/db/database.dart';
import 'package:server/src/schedules/schedules_controller.dart';
import 'package:server/src/schedules/schedules_dao.dart';
import 'package:server/src/services/operations_controller.dart';
import 'package:server/src/services/operations_dao.dart';
import 'package:server/src/services/services_controller.dart';
import 'package:server/src/services/services_dao.dart';
import 'package:server/src/users/users_controller.dart';
import 'package:server/src/users/users_dao.dart';
import 'package:server/src/vehicles/vehicles_controller.dart';
import 'package:server/src/vehicles/vehicles_dao.dart';
import 'package:shared/api.dart';
import 'package:shared/time.dart';

Map<String, Controller> createApiControllers({
  required TenantConnection connection,
  required OAuth oauth,
  required SessionsDAO sessions,
  required UsersDAO users,
  required UriBuilder uriFor,
  required Now now,
}) {
  ScopedDatabase scoped(String ownerId) => ScopedDatabase(ownerId, connection);

  VehiclesDAO vehicles(String ownerId) => VehiclesDAO(scoped(ownerId), now: now);
  SchedulesDAO schedules(String ownerId) => SchedulesDAO(scoped(ownerId), now: now);
  ServicesDAO services(String ownerId) => ServicesDAO(scoped(ownerId), now: now);
  OperationsDAO operations(String ownerId) => OperationsDAO(scoped(ownerId), now: now);

  return {
    ResourceType.sessions: SessionsController(oauth, sessions, users, uriFor),
    ResourceType.users: UsersController(users),
    ResourceType.vehicles: VehiclesController(
      vehicles,
      schedules,
      services,
      operations,
      uriFor,
      now: now,
    ),
    ResourceType.operations: OperationsController(operations, uriFor),
    ResourceType.schedules: SchedulesController(schedules, uriFor),
    ResourceType.services: ServicesController(services, operations, uriFor, now: now),
  };
}
