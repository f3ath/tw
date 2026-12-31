import 'package:app/app/create_conflict.dart';
import 'package:app/app/service_repo.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:shared/client.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';

class BackendServiceRepo(final TwApiClient _client) implements ServiceRepo {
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
