import 'dart:async';

import 'package:app/app/auth_service.dart';
import 'package:app/app/create_conflict.dart';
import 'package:app/app/operation_repo.dart';
import 'package:app/app/schedule_repo.dart';
import 'package:app/app/service_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:app/testing/in_memory_user_repo.dart';
import 'package:app/testing/request_gate.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';

class InMemoryAuthService({required final InMemoryUserRepo _userRepo}) implements AuthService {
  @override
  Future<UserRecord?> restoreSession() async => null;

  @override
  Future<UserRecord> login({
    Duration pollInterval = const Duration(seconds: 1),
    Duration pollTimeout = const Duration(seconds: 10),
  }) async => _userRepo.user;

  @override
  Future<void> logout() async {}
}

class InMemoryVehicleRepo({Iterable<VehicleRecord> initialVehicles = const []}) implements VehicleRepo {
  final vehicles = <String, VehicleRecord>{for (final vehicle in initialVehicles) vehicle.id: vehicle};
  final createVehicleIds = <String>[];
  var listVehiclesCalls = 0;

  final _listVehiclesGate = RequestGate();
  final _createVehicleGate = RequestGate();
  final _updateVehicleGate = RequestGate();
  final _deleteVehicleGate = RequestGate();

  Completer<void> pauseNextListVehicles() => _listVehiclesGate.pause();

  Completer<void> pauseNextCreateVehicle() => _createVehicleGate.pause();

  Completer<void> pauseNextUpdateVehicle() => _updateVehicleGate.pause();

  Completer<void> pauseNextDeleteVehicle() => _deleteVehicleGate.pause();

  @override
  Future<void> createVehicle({
    required String id,
    required String name,
    required CalendarDate manufactureDate,
    required MileageUnit mileageUnit,
    String details = '',
  }) async {
    createVehicleIds.add(id);
    await _createVehicleGate.wait();
    if (vehicles.containsKey(id)) throw const CreateConflict();
    vehicles[id] = VehicleRecord(
      id,
      name: name,
      manufactureDate: manufactureDate,
      mileageUnit: mileageUnit,
      details: details,
    );
  }

  @override
  Future<List<VehicleRecord>> listVehicles() async {
    listVehiclesCalls++;
    await _listVehiclesGate.wait();
    return vehicles.values.toList();
  }

  @override
  Future<void> updateVehicle(
    String id, {
    required String name,
    required CalendarDate manufactureDate,
    MileageUnit? mileageUnit,
    String? details,
  }) async {
    await _updateVehicleGate.wait();
    final existing = vehicles[id];
    if (existing == null) {
      throw StateError('Vehicle not found');
    }
    vehicles[id] = VehicleRecord(
      id,
      name: name,
      manufactureDate: manufactureDate,
      mileageUnit: mileageUnit ?? existing.mileageUnit,
      details: details ?? existing.details,
    );
  }

  @override
  Future<void> deleteVehicle(String id) async {
    await _deleteVehicleGate.wait();
    if (vehicles.remove(id) == null) throw StateError('Invalid id');
  }
}

class InMemoryScheduleRepo({Iterable<ScheduleRecord> initialSchedules = const []})
    implements ScheduleRepo {
  final schedules = <String, ScheduleRecord>{
    for (final schedule in initialSchedules) schedule.id: schedule,
  };
  final createScheduleIds = <String>[];
  var listSchedulesCalls = 0;
  final _listSchedulesGate = RequestGate();
  final _createScheduleGate = RequestGate();
  final _updateScheduleGate = RequestGate();
  final _deleteScheduleGate = RequestGate();

  Completer<void> pauseNextListSchedules() => _listSchedulesGate.pause();

  Completer<void> pauseNextCreateSchedule() => _createScheduleGate.pause();

  Completer<void> pauseNextUpdateSchedule() => _updateScheduleGate.pause();

  Completer<void> pauseNextDeleteSchedule() => _deleteScheduleGate.pause();

  @override
  Future<List<ScheduleRecord>> listSchedules(String vehicleId) async {
    listSchedulesCalls++;
    await _listSchedulesGate.wait();
    return schedules.values.where((schedule) => schedule.vehicleId == vehicleId).toList();
  }

  @override
  Future<void> createSchedule(
    String vehicleId, {
    required String id,
    required String name,
    int? intervalDistance,
    int? intervalMonths,
    String details = '',
  }) async {
    createScheduleIds.add(id);
    await _createScheduleGate.wait();
    if (schedules.containsKey(id)) throw const CreateConflict();
    schedules[id] = ScheduleRecord(
      id: id,
      vehicleId: vehicleId,
      name: name,
      intervalDistance: intervalDistance,
      intervalMonths: intervalMonths,
      details: details,
    );
  }

  @override
  Future<void> updateSchedule(
    String scheduleId, {
    required String name,
    required int? intervalDistance,
    required int? intervalMonths,
    required String details,
  }) async {
    await _updateScheduleGate.wait();
    final original = schedules[scheduleId];
    if (original == null) throw StateError('Schedule not found');
    schedules[scheduleId] = ScheduleRecord(
      id: original.id,
      vehicleId: original.vehicleId,
      name: name,
      intervalDistance: intervalDistance,
      intervalMonths: intervalMonths,
      details: details,
      isArchived: original.isArchived,
    );
  }

  @override
  Future<void> deleteSchedule(String scheduleId) async {
    await _deleteScheduleGate.wait();
    if (schedules.remove(scheduleId) == null) throw StateError('Schedule not found');
  }
}

class InMemoryServiceRepo({Iterable<ServiceRecord> initialServices = const []}) implements ServiceRepo {
  final services = <String, ServiceRecord>{for (final service in initialServices) service.id: service};
  final createServiceIds = <String>[];
  Map<String, OperationRecord>? _operations;
  var listServicesCalls = 0;
  var updateServiceCalls = 0;
  var deleteServiceCalls = 0;
  final _listServicesGate = RequestGate();
  final _createServiceGate = RequestGate();
  final _updateServiceGate = RequestGate();
  final _deleteServiceGate = RequestGate();

  Completer<void> pauseNextListServices() => _listServicesGate.pause();

  Completer<void> pauseNextCreateService() => _createServiceGate.pause();

  Completer<void> pauseNextUpdateService() => _updateServiceGate.pause();

  Completer<void> pauseNextDeleteService() => _deleteServiceGate.pause();

  @override
  Future<List<ServiceRecord>> listServices(String vehicleId) async {
    listServicesCalls++;
    await _listServicesGate.wait();
    final vehicleServices = services.values.where((service) => service.vehicleId == vehicleId);
    final operations = _operations;
    if (operations == null) return vehicleServices.toList();

    final operationsByService = <String, List<OperationRecord>>{};
    for (final operation in operations.values) {
      (operationsByService[operation.serviceId] ??= []).add(operation);
    }
    return vehicleServices.map((service) {
      final operations = operationsByService[service.id] ?? const <OperationRecord>[];
      if (operations.isEmpty && service.operations.isEmpty) return service;
      return ServiceRecord(
        service.id,
        vehicleId: service.vehicleId,
        date: service.date,
        odometer: service.odometer,
        details: service.details,
        operations: List.unmodifiable(operations),
      );
    }).toList();
  }

  @override
  Future<void> deleteService(String serviceId) async {
    deleteServiceCalls++;
    await _deleteServiceGate.wait();
    if (services.remove(serviceId) == null) throw StateError('Service not found');
  }

  @override
  Future<ServiceRecord> createService(
    String vehicleId, {
    required String id,
    required CalendarDate date,
    required int odometer,
    String details = '',
  }) async {
    createServiceIds.add(id);
    await _createServiceGate.wait();
    if (services.containsKey(id)) throw const CreateConflict();
    final service = ServiceRecord(
      id,
      vehicleId: vehicleId,
      date: date,
      odometer: odometer,
      details: details,
    );
    services[id] = service;
    return service;
  }

  @override
  Future<void> updateService(
    String serviceId, {
    required CalendarDate date,
    required int odometer,
    required String details,
  }) async {
    updateServiceCalls++;
    await _updateServiceGate.wait();
    final original = services[serviceId];
    if (original == null) throw StateError('Service not found');
    services[serviceId] = ServiceRecord(
      original.id,
      vehicleId: original.vehicleId,
      date: date,
      odometer: odometer,
      details: details,
      operations: original.operations,
    );
  }
}

class InMemoryOperationRepo({
  Iterable<OperationRecord> initialOperations = const [],
  InMemoryServiceRepo? serviceRepo,
  InMemoryScheduleRepo? scheduleRepo,
}) implements OperationRepo {
  this {
    if (serviceRepo != null) serviceRepo._operations = operations;
  }

  final _serviceRepo = serviceRepo ?? InMemoryServiceRepo();
  final _scheduleRepo = scheduleRepo ?? InMemoryScheduleRepo();
  final operations = <String, OperationRecord>{
    for (final operation in initialOperations) operation.id: operation,
  };
  final createOperationIds = <String>[];
  var listOperationsCalls = 0;
  final _listOperationsGate = RequestGate();
  final _createOperationGate = RequestGate();
  final _updateOperationGate = RequestGate();
  final _deleteOperationGate = RequestGate();

  Completer<void> pauseNextListOperations() => _listOperationsGate.pause();

  Completer<void> pauseNextCreateOperation() => _createOperationGate.pause();

  Completer<void> pauseNextUpdateOperation() => _updateOperationGate.pause();

  Completer<void> pauseNextDeleteOperation() => _deleteOperationGate.pause();

  @override
  Future<List<OperationRecord>> listOperations(String serviceId) async {
    listOperationsCalls++;
    await _listOperationsGate.wait();
    return operations.values.where((operation) => operation.serviceId == serviceId).toList();
  }

  @override
  Future<void> createOperation(
    String serviceId, {
    required String id,
    required String name,
    String details = '',
  }) async {
    createOperationIds.add(id);
    await _createOperationGate.wait();
    _addOperation(serviceId, id: id, name: name, details: details);
  }

  @override
  Future<void> createOperationFromSchedule(
    String serviceId, {
    required String id,
    required String scheduleId,
    String details = '',
  }) async {
    createOperationIds.add(id);
    await _createOperationGate.wait();
    final service = _serviceRepo.services[serviceId];
    if (service == null) throw Exception('Service not found');
    final schedule = _scheduleRepo.schedules[scheduleId];
    if (schedule == null) throw Exception('Schedule not found');
    if (schedule.vehicleId != service.vehicleId) {
      throw Exception('Schedule belongs to another vehicle');
    }
    if (schedule.isArchived) throw Exception('Schedule is archived');
    if (operations.values.any(
      (operation) =>
          operation.id != id &&
          operation.serviceId == serviceId &&
          operation.scheduleId == scheduleId,
    )) {
      throw Exception('Schedule already recorded in this service');
    }
    _addOperation(
      serviceId,
      id: id,
      name: schedule.name,
      details: details,
      scheduleId: schedule.id,
    );
  }

  @override
  Future<void> updateOperation(
    String operationId, {
    required String name,
    required String details,
    required String? scheduleId,
  }) async {
    await _updateOperationGate.wait();
    final original = operations[operationId];
    if (original == null) throw Exception('Operation not found');
    if (scheduleId != null) {
      final service = _serviceRepo.services[original.serviceId];
      final schedule = _scheduleRepo.schedules[scheduleId];
      if (service == null || schedule == null || schedule.vehicleId != service.vehicleId) {
        throw Exception('Invalid schedule');
      }
      if (schedule.isArchived && scheduleId != original.scheduleId) {
        throw Exception('Schedule is archived');
      }
      if (operations.values.any(
        (operation) =>
            operation.id != operationId &&
            operation.serviceId == original.serviceId &&
            operation.scheduleId == scheduleId,
      )) {
        throw Exception('Schedule already recorded in this service');
      }
    }
    operations[operationId] = OperationRecord(
      original.id,
      serviceId: original.serviceId,
      scheduleId: scheduleId,
      name: name,
      details: details,
    );
  }

  @override
  Future<void> deleteOperation(String operationId) async {
    await _deleteOperationGate.wait();
    if (operations.remove(operationId) == null) throw Exception('Operation not found');
  }

  void _addOperation(
    String serviceId, {
    required String id,
    required String name,
    required String details,
    String? scheduleId,
  }) {
    if (operations.containsKey(id)) throw const CreateConflict();
    operations[id] = OperationRecord(
      id,
      serviceId: serviceId,
      name: name,
      details: details,
      scheduleId: scheduleId,
    );
  }
}
