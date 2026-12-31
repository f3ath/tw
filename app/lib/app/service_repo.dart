import 'package:shared/model.dart';
import 'package:shared/time.dart';

abstract interface class ServiceRepo {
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
}
