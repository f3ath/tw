import 'package:http_interop/http_interop.dart';
import 'package:json_api/client.dart';
import 'package:json_api/document.dart';
import 'package:json_api/query.dart';
import 'package:json_api/routing.dart';
import 'package:shared/model.dart';
import 'package:shared/src/api/resource_type.dart';
import 'package:shared/src/client/resource_to_model.dart';
import 'package:shared/time.dart';

class TwApiClient(UriDesign urlDesign, Handler handler) {
  this {
    api = RoutingClient(urlDesign.uri, Client(_auth.wrap(handler)));
  }

  final _auth = BearerAuth();

  late final RoutingClient api;

  /// Auth token
  String? get token => _auth.token;
  set token(String? val) {
    _auth.token = val;
  }

  /// Operations

  Future<List<OperationRecord>> listOperations(String serviceId) async =>
      (await api.fetchRelatedCollection(
        ResourceType.services,
        serviceId,
        'operations',
      )).collection.map((it) => it.toOperation()).toList();

  Future<OperationRecord> createOperation(
    String serviceId, {
    String? id,
    String? scheduleId,
    String? name,
    String? details,
  }) async {
    final one = {
      'service': Identifier(ResourceType.services, serviceId),
      if (scheduleId != null) 'schedule': Identifier(ResourceType.schedules, scheduleId),
    };
    final attributes = {'name': ?name, 'details': ?details};
    final resource = id == null
        ? (await api.createNew(ResourceType.operations, one: one, attributes: attributes)).resource
        : (await api.create(
            ResourceType.operations,
            id,
            one: one,
            attributes: attributes,
          )).resource;
    if (resource == null) {
      throw InvalidResponse('Missing created operation');
    }
    return resource.toOperation();
  }

  Future<OperationRecord?> updateOperation(
    String operationId, {
    String? scheduleId,
    String? name,
    String? details,
  }) async {
    final response = await api.updateResource(
      ResourceType.operations,
      operationId,
      one: {'schedule': scheduleId == null ? null : Identifier(ResourceType.schedules, scheduleId)},
      attributes: {'name': ?name, 'details': ?details},
    );
    return response.resource?.toOperation();
  }

  Future<void> deleteOperation(String operationId) async {
    await api.deleteResource(ResourceType.operations, operationId);
  }

  /// Schedules

  Future<List<ScheduleRecord>> listSchedules(String vehicleId) async {
    final response = await api.fetchRelatedCollection(ResourceType.vehicles, vehicleId, 'schedule');
    return response.collection
        .map((resource) => resource.toSchedule(included: response.included))
        .toList();
  }

  Future<ScheduleRecord> createSchedule(
    String vehicleId, {
    String? id,
    required String name,
    int? intervalDistance,
    int? intervalMonths,
    String details = '',
  }) async {
    final one = {'vehicle': Identifier(ResourceType.vehicles, vehicleId)};
    final attributes = {
      'name': name,
      'interval_distance': intervalDistance,
      'interval_months': intervalMonths,
      'details': details,
    };
    if (id != null) {
      final response = await api.create(
        ResourceType.schedules,
        id,
        one: one,
        attributes: attributes,
      );
      final resource = response.resource;
      if (resource == null) {
        throw InvalidResponse('Missing created schedule');
      }
      return resource.toSchedule();
    }
    final response = await api.createNew(ResourceType.schedules, one: one, attributes: attributes);
    return response.resource.toSchedule();
  }

  Future<ScheduleRecord?> updateSchedule(
    String scheduleId, {
    required String name,
    required int? intervalDistance,
    required int? intervalMonths,
    String? details,
    bool? isArchived,
  }) async {
    final response = await api.updateResource(
      ResourceType.schedules,
      scheduleId,
      attributes: {
        'name': name,
        'interval_distance': intervalDistance,
        'interval_months': intervalMonths,
        'details': ?details,
        'is_archived': ?isArchived,
      },
    );
    return response.resource?.toSchedule();
  }

  Future<void> deleteSchedule(String scheduleId) async {
    await api.deleteResource(ResourceType.schedules, scheduleId);
  }

  /// Services

  Future<List<ServiceRecord>> listServices(String vehicleId, {bool includeOperations = false}) async {
    final response = await api.fetchRelatedCollection(
      ResourceType.vehicles,
      vehicleId,
      'service',
      query: [
        if (includeOperations) Include(['operations']),
      ],
    );
    final operationsById = {
      for (final resource in response.included)
        if (resource.type == ResourceType.operations) resource.id: resource.toOperation(),
    };
    return response.collection.map((resource) {
      final operations = resource.many('operations') ?? const <Identifier>[];
      return resource.toService(
        operations: List.unmodifiable(
          operations
              .where((identifier) => identifier.type == ResourceType.operations)
              .map((identifier) => operationsById[identifier.id])
              .whereType<OperationRecord>(),
        ),
      );
    }).toList();
  }

  Future<ServiceRecord> createService(
    String vehicleId, {
    String? id,
    required CalendarDate date,
    required int odometer,
    String details = '',
  }) async {
    final one = {'vehicle': Identifier(ResourceType.vehicles, vehicleId)};
    final attributes = {'date': date.toIsoDateString(), 'odometer': odometer, 'details': details};
    final resource = id == null
        ? (await api.createNew(ResourceType.services, one: one, attributes: attributes)).resource
        : (await api.create(ResourceType.services, id, one: one, attributes: attributes)).resource;
    if (resource == null) {
      throw InvalidResponse('Missing created service');
    }
    return resource.toService();
  }

  Future<ServiceRecord?> updateService(
    String serviceId, {
    required CalendarDate date,
    required int odometer,
    String? details,
  }) async {
    final response = await api.updateResource(
      ResourceType.services,
      serviceId,
      attributes: {'date': date.toIsoDateString(), 'odometer': odometer, 'details': ?details},
    );
    return response.resource?.toService();
  }

  Future<void> deleteService(String serviceId) async {
    await api.deleteResource(ResourceType.services, serviceId);
  }

  /// Sessions

  Future<SessionRecord> createSession() async {
    final response = await api.createNew(ResourceType.sessions);
    final resource = response.resource;
    final token = resource.attributes['token'];
    if (token is! String) {
      throw InvalidResponse('Missing session token');
    }
    this.token = token;
    return resource.toSession();
  }

  Future<List<Resource>> listSessions() async =>
      (await api.fetchCollection(ResourceType.sessions)).collection;

  Future<SessionRecord> fetchSession(String id) async {
    final r = await api.fetchResource(ResourceType.sessions, id);
    return r.resource.toSession();
  }

  Future<SessionRecord> fetchCurrentSession() async {
    if (token == null) {
      throw StateError('Unauthenticated');
    }
    return fetchSession('current');
  }

  Future<void> deleteCurrentSession() async {
    if (token == null) {
      throw StateError('Unauthenticated');
    }
    try {
      await api.deleteResource(ResourceType.sessions, 'current');
    } finally {
      token = null;
    }
  }

  Future<void> deleteSessionById(String id) async =>
      await api.deleteResource(ResourceType.sessions, id);

  /// Users

  Future<UserRecord?> fetchCurrentUser() async {
    if (token == null) {
      throw StateError('Unauthenticated');
    }
    final resource = (await api.fetchRelatedResource(
      ResourceType.sessions,
      'current',
      'user',
    )).resource;
    return resource?.toUser();
  }

  Future<UserRecord> updateUser(String id, {required bool sampleGaragePromptDisabled}) async {
    final response = await api.updateResource(
      ResourceType.users,
      id,
      attributes: {'sample_garage_prompt_disabled': sampleGaragePromptDisabled},
    );
    final resource = response.resource;
    if (resource == null) throw InvalidResponse('Missing updated user');
    return resource.toUser();
  }

  /// Vehicles

  Future<VehicleRecord> createVehicle({
    String? id,
    required String name,
    required CalendarDate manufactureDate,
    MileageUnit mileageUnit = MileageUnit.mi,
    String details = '',
  }) async {
    final attributes = {
      'name': name,
      if (details.isNotEmpty) 'details': details,
      'manufacture_date': manufactureDate.toIsoDateString(),
      'mileage_unit': mileageUnit.name,
    };
    final resource = id == null
        ? (await api.createNew(ResourceType.vehicles, attributes: attributes)).resource
        : (await api.create(ResourceType.vehicles, id, attributes: attributes)).resource;
    if (resource == null) {
      throw InvalidResponse('Missing created vehicle');
    }
    return resource.toVehicle();
  }

  Future<List<VehicleRecord>> listVehicles({Iterable<QueryEncodable> query = const []}) async =>
      (await api.fetchCollection(
        ResourceType.vehicles,
        query: query,
      )).collection.map((it) => it.toVehicle()).toList();

  Future<VehicleRecord> fetchVehicle(String id) async =>
      (await api.fetchResource(ResourceType.vehicles, id)).resource.toVehicle();

  Future<VehicleRecord?> updateVehicle(
    String id, {
    String? name,
    CalendarDate? manufactureDate,
    MileageUnit? mileageUnit,
    String? details,
  }) async {
    final response = await api.updateResource(
      ResourceType.vehicles,
      id,
      attributes: {
        'name': ?name,
        'details': ?details,
        'mileage_unit': ?mileageUnit?.name,
        if (manufactureDate != null) 'manufacture_date': manufactureDate.toIsoDateString(),
      },
    );
    return response.resource?.toVehicle();
  }

  Future<void> deleteVehicle(String id) async {
    await api.deleteResource(ResourceType.vehicles, id);
  }
}

class InvalidResponse(final String message) implements Exception;
