import 'package:shared/model.dart';

abstract interface class OperationRepo {
  Future<List<OperationRecord>> listOperations(String serviceId);

  Future<void> createOperation(
    String serviceId, {
    required String id,
    required String name,
    String details = '',
  });

  Future<void> updateOperation(
    String operationId, {
    required String name,
    required String details,
    required String? scheduleId,
  });

  Future<void> deleteOperation(String operationId);

  Future<void> createOperationFromSchedule(
    String serviceId, {
    required String id,
    required String scheduleId,
    String details = '',
  });
}
