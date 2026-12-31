import 'package:app/app/create_conflict.dart';
import 'package:app/app/operation_repo.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:shared/client.dart';
import 'package:shared/model.dart';

class BackendOperationRepo(final TwApiClient _client) implements OperationRepo {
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
  }) async {
    try {
      await _client.createOperation(
        serviceId,
        id: id,
        name: name,
        scheduleId: scheduleId,
        details: details,
      );
    } on RequestFailure catch (error) {
      if (error.rawResponse.httpResponse.statusCode != 409) rethrow;
      throw const CreateConflict();
    }
  }
}
