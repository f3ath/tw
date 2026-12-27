import 'package:app/app/create_conflict.dart';
import 'package:app/app/vehicle_repo.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:shared/api.dart' show TwApiClient;
import 'package:shared/cache.dart';
import 'package:shared/records.dart';
import 'package:shared/time.dart';

class BackendVehicleRepo(final TwApiClient _client, final Cache _cache) implements VehicleRepo {
  static const _garageKey = 'garage';
  @override
  Future<List<VehicleRecord>> list() => _cache.read(_garageKey, _client.listVehicles);

  @override
  Future<void> create({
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
  Future<void> update(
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
  Future<void> delete(String id) {
    try {
      return _client.deleteVehicle(id);
    } finally {
      _cache.delete(_garageKey);
    }
  }
}
