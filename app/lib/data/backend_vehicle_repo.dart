import 'package:app/app/create_conflict.dart';
import 'package:app/app/service_repo.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:shared/cache.dart';
import 'package:shared/client.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';

class BackendVehicleRepo(final TwApiClient _client, final Cache _cache)
    implements VehicleRepo, ServiceRepo {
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
      await _client.createVehicle(
        id: id,
        name: name,
        manufactureDate: manufactureDate,
        mileageUnit: mileageUnit,
        details: details,
      );
    } on RequestFailure catch (error) {
      if (error.rawResponse.httpResponse.statusCode != 409) rethrow;
      throw const CreateConflict();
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
  Future<List<ServiceRecord>> listServices(String vehicleId) =>
      _client.listServices(vehicleId, includeOperations: true);

  @override
  Future<ServiceRecord> createService(
    String vehicleId, {
    required String id,
    required CalendarDate date,
    required int odometer,
    String details = '',
  }) async {
    try {
      return await _client.createService(
        vehicleId,
        id: id,
        date: date,
        odometer: odometer,
        details: details,
      );
    } on RequestFailure catch (error) {
      if (error.rawResponse.httpResponse.statusCode != 409) rethrow;
      throw const CreateConflict();
    }
  }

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
}
