import 'dart:collection';

import 'package:shared/src/model/service.dart';

/// Service history of a single vehicle, oldest first
class ServiceHistory(Iterable<Service> records) with IterableMixin<Service> {
  final List<Service> _records = records.toList()..sort((a, b) => a.date.compareTo(b.date));

  final _byId = <String, Service>{for (final r in records) r.id: r};

  Service? getById(String id) => _byId[id];

  Service? get latest => _records.lastOrNull;

  @override
  Iterator<Service> get iterator => _records.iterator;
}
