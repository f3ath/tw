import 'dart:collection';

import 'package:shared/model.dart';
import 'package:shared/time.dart';

class Service(final ServiceRecord _record, Iterable<OperationRecord> operations)
    with IterableMixin<OperationRecord> {
  final List<OperationRecord> _operations = operations.toList();
  final schedules = Set.unmodifiable(operations.map((it) => it.scheduleId).whereType<String>());
  String get id => _record.id;
  CalendarDate get date => _record.date;
  Odometer get odometer => Odometer(date: date, value: _record.odometer);
  String get details => _record.details;

  @override
  Iterator<OperationRecord> get iterator => _operations.iterator;
}
