import 'package:app/app/create_conflict.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:shared/cache.dart';
import 'package:shared/client.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';

class BackendVehicleRepo(final TwApiClient _client, final Cache _cache) implements VehicleRepo {
  static const _garageKey = 'garage';

  @override
  Future<List<VehicleRecord>> listVehicles() => _cache.read(_garageKey, _client.listVehicles);

  @override
  Future<void> createVehicle({
    required String id,
    required String name,
    required CalendarDate manufactureDate,
    required MileageUnit mileageUnit,
    String details = '',
  }) async {
    try {
      await _create(
        () => _client.createVehicle(
          id: id,
          name: name,
          manufactureDate: manufactureDate,
          mileageUnit: mileageUnit,
          details: details,
        ),
      );
    } finally {
      _cache.delete(_garageKey);
    }
  }

  @override
  Future<void> updateVehicle(
    String id, {
    required String name,
    required CalendarDate manufactureDate,
    MileageUnit? mileageUnit,
    String? details,
  }) async {
    try {
      await _client.updateVehicle(
        id,
        name: name,
        manufactureDate: manufactureDate,
        mileageUnit: mileageUnit,
        details: details,
      );
    } finally {
      _cache.delete(_garageKey);
    }
  }

  @override
  Future<void> deleteVehicle(String id) {
    try {
      return _client.deleteVehicle(id);
    } finally {
      _cache.delete(_garageKey);
    }
  }

  @override
  Future<List<ScheduleRecord>> listSchedules(String vehicleId) => _client.listSchedules(vehicleId);

  @override
  Future<void> createSchedule(
    String vehicleId, {
    required String id,
    required String name,
    int? intervalDistance,
    int? intervalMonths,
    String details = '',
  }) => _create(
    () => _client.createSchedule(
      vehicleId,
      id: id,
      name: name,
      intervalDistance: intervalDistance,
      intervalMonths: intervalMonths,
      details: details,
    ),
  );

  @override
  Future<void> updateSchedule(
    String scheduleId, {
    required String name,
    required int? intervalDistance,
    required int? intervalMonths,
    required String details,
  }) async {
    await _client.updateSchedule(
      scheduleId,
      name: name,
      intervalDistance: intervalDistance,
      intervalMonths: intervalMonths,
      details: details,
    );
  }

  @override
  Future<void> deleteSchedule(String scheduleId) => _client.deleteSchedule(scheduleId);

  @override
  Future<List<ServiceRecord>> listServices(String vehicleId) =>
      _client.listServices(vehicleId, includeOperations: true);

  @override
  Future<ServiceRecord> createService(
    String vehicleId, {
    required String id,
    required CalendarDate date,
    required int odometer,
    String details = '',
  }) => _create(
    () =>
        _client.createService(vehicleId, id: id, date: date, odometer: odometer, details: details),
  );

  @override
  Future<void> updateService(
    String serviceId, {
    required CalendarDate date,
    required int odometer,
    required String details,
  }) async {
    await _client.updateService(serviceId, date: date, odometer: odometer, details: details);
  }

  @override
  Future<void> deleteService(String serviceId) => _client.deleteService(serviceId);

  @override
  Future<List<OperationRecord>> listOperations(String serviceId) =>
      _client.listOperations(serviceId);

  @override
  Future<void> createOperation(
    String serviceId, {
    required String id,
    required String name,
    String details = '',
  }) => _createOperation(serviceId, id: id, name: name, details: details);

  @override
  Future<void> updateOperation(
    String operationId, {
    required String name,
    required String details,
    required String? scheduleId,
  }) async {
    await _client.updateOperation(
      operationId,
      name: name,
      details: details,
      scheduleId: scheduleId,
    );
  }

  @override
  Future<void> deleteOperation(String operationId) => _client.deleteOperation(operationId);

  @override
  Future<void> createOperationFromSchedule(
    String serviceId, {
    required String id,
    required String scheduleId,
    String details = '',
  }) => _createOperation(serviceId, id: id, scheduleId: scheduleId, details: details);

  Future<void> _createOperation(
    String serviceId, {
    required String id,
    String? name,
    String? scheduleId,
    required String details,
  }) => _create(
    () => _client.createOperation(
      serviceId,
      id: id,
      name: name,
      scheduleId: scheduleId,
      details: details,
    ),
  );

  Future<T> _create<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on RequestFailure catch (error) {
      if (error.rawResponse.httpResponse.statusCode != 409) rethrow;
      throw const CreateConflict();
    }
  }
}
