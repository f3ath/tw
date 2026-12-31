import 'dart:convert';

import 'package:app/app/create_conflict.dart';
import 'package:app/data/backend_vehicle_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:http_interop_http/http_interop_http.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:json_api/routing.dart';
import 'package:shared/api.dart';
import 'package:shared/cache.dart';
import 'package:shared/client.dart';
import 'package:shared/time.dart';

const _id = '12345678-abcd-4abc-8abc-1234567890ab';
const _vehicleId = '92345678-abcd-4abc-8abc-1234567890ab';
const _serviceId = '22345678-abcd-4abc-8abc-1234567890ab';
const _scheduleId = '32345678-abcd-4abc-8abc-1234567890ab';

void main() {
  const vehicle = {
    'vehicle': {
      'data': {'type': ResourceType.vehicles, 'id': _vehicleId},
    },
  };
  _testCreate(
    'createVehicle',
    path: '/api/v0/vehicles',
    create: (repo) => repo.createVehicle(
      id: _id,
      name: 'Civic',
      manufactureDate: CalendarDate(2020),
      mileageUnit: .mi,
    ),
  );
  _testCreate(
    'createSchedule',
    path: '/api/v0/schedules',
    relationships: vehicle,
    create: (repo) =>
        repo.createSchedule(_vehicleId, id: _id, name: 'Inspection', intervalMonths: 6),
  );
  _testCreate(
    'createService',
    path: '/api/v0/services',
    relationships: vehicle,
    create: (repo) =>
        repo.createService(_vehicleId, id: _id, date: CalendarDate(2026), odometer: 42),
  );
  for (final linked in [false, true]) {
    _testCreate(
      linked ? 'createOperationFromSchedule' : 'createOperation',
      path: '/api/v0/operations',
      relationships: {
        'service': {
          'data': {'type': ResourceType.services, 'id': _serviceId},
        },
        if (linked)
          'schedule': {
            'data': {'type': ResourceType.schedules, 'id': _scheduleId},
          },
      },
      create: (repo) => linked
          ? repo.createOperationFromSchedule(_serviceId, id: _id, scheduleId: _scheduleId)
          : repo.createOperation(_serviceId, id: _id, name: 'Inspection'),
    );
  }
}

void _testCreate(
  String method, {
  required String path,
  Map<String, Object>? relationships,
  required Future<void> Function(BackendVehicleRepo) create,
}) {
  for (final status in [409, 503]) {
    test('$method sends draft and related IDs and handles HTTP $status', () async {
      final httpClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, path);
        expect(
          jsonDecode(request.body),
          containsPair(
            'data',
            allOf([
              containsPair('id', _id),
              if (relationships != null) containsPair('relationships', relationships),
            ]),
          ),
        );
        return http.Response('', status);
      });
      addTearDown(httpClient.close);
      final client = TwApiClient(
        StandardUriDesign(Uri.parse('https://example.test/api/v0')),
        httpClient.sendInterop,
      );
      final repo = BackendVehicleRepo(client, MemoryCache());
      await expectLater(
        create(repo),
        throwsA(status == 409 ? isA<CreateConflict>() : isA<RequestFailure>()),
      );
    });
  }
}
