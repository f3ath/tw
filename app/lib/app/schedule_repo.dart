import 'package:shared/model.dart';

abstract interface class ScheduleRepo {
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
}
