import 'package:shared/model.dart';
import 'package:shared/time.dart';

abstract interface class VehicleRepo {
  Future<List<VehicleRecord>> listVehicles();

  Future<void> createVehicle({
    required String id,
    required String name,
    required CalendarDate manufactureDate,
    required MileageUnit mileageUnit,
    String details = '',
  });

  Future<void> updateVehicle(
    String id, {
    required String name,
    required CalendarDate manufactureDate,
    MileageUnit? mileageUnit,
    String? details,
  });

  Future<void> deleteVehicle(String id);

  Future<List<ScheduleRecord>> listSchedules(String vehicleId);

  Future<void> createSchedule(
    String vehicleId, {
    required String id,
    required String name,
    int? intervalDistance,
    int? intervalMonths,
    String details = '',
  });

  Future<void> updateSchedule(
    String scheduleId, {
    required String name,
    required int? intervalDistance,
    required int? intervalMonths,
    required String details,
  });

  Future<void> deleteSchedule(String scheduleId);

  Future<List<ServiceRecord>> listServices(String vehicleId);

  Future<ServiceRecord> createService(
    String vehicleId, {
    required String id,
    required CalendarDate date,
    required int odometer,
    String details = '',
  });

  Future<void> updateService(
    String serviceId, {
    required CalendarDate date,
    required int odometer,
    required String details,
  });

  Future<void> deleteService(String serviceId);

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
