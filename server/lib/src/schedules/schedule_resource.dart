import 'package:json_api/document.dart';
import 'package:server/src/schedules/schedule_row.dart';
import 'package:server/src/services/service_resource.dart';
import 'package:shared/api.dart';
import 'package:shared/model.dart' show Schedule;
import 'package:shared/time.dart';

class ScheduleResource(ScheduleRow record) extends Resource {
  this : super(ResourceType.schedules, record.id) {
    attributes.addAll({
      'name': record.name,
      'interval_distance': record.intervalDistance,
      'interval_months': record.intervalMonths,
      'details': record.details,
      'is_archived': record.isArchived,
    });
    relationships['vehicle'] = ToOne(Identifier(ResourceType.vehicles, record.vehicleId));
  }

  static OutboundDataDocument document(ScheduleRow record) =>
      OutboundDataDocument.resource(ScheduleResource(record));

  static OutboundDataDocument collection(Iterable<ScheduleRow> records) =>
      OutboundDataDocument.collection(records.map(ScheduleResource.new));

  static OutboundDataDocument vehicleCollection(
    Iterable<ScheduleRow> records,
    CalendarDate manufactureDate,
  ) {
    final schedules = <ScheduleResource>[];
    final services = <String, ServiceResource>{};
    for (final record in records) {
      final schedule = ScheduleResource(record);
      final performed = record.lastPerformed;
      schedule.attributes['nextDue'] = _nextDueAttributes(record, manufactureDate);
      schedule.relationships['lastPerformed'] = ToOne(
        performed == null ? null : Identifier(ResourceType.services, performed.id),
      );
      schedules.add(schedule);
      if (performed != null) {
        services.putIfAbsent(performed.id, () => ServiceResource(performed));
      }
    }
    return OutboundDataDocument.collection(schedules)..included.addAll(services.values);
  }

  static Map<String, Object> _nextDueAttributes(ScheduleRow record, CalendarDate manufactureDate) {
    final due = Schedule.calculateNextDue(
      manufactureDate: manufactureDate,
      months: record.intervalMonths,
      distance: record.intervalDistance,
      lastDate: record.lastPerformed?.date,
      lastOdometer: record.lastPerformed?.odometer,
    );
    return {'date': ?due.date?.toIsoDateString(), 'odometer': ?due.odometer};
  }
}
