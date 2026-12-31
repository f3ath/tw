import 'package:shared/model.dart';
import 'package:shared/src/model/service_history.dart';
import 'package:shared/time.dart';

class Vehicle(final VehicleRecord _record, final ServiceHistory _services)
    implements VehicleRecord {
 // {
  String get id => _record.id;
  String get name => _record.name;
  CalendarDate get manufactureDate => _record.manufactureDate;
  MileageUnit get mileageUnit => _record.mileageUnit;
  String get details => _record.details;
  Odometer get odometer => _services.latest?.odometer ?? Odometer(date: manufactureDate, value: 0);
}
