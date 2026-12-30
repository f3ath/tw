import 'package:json_api/client.dart';
import 'package:json_api/http.dart';
import 'package:json_api/query.dart';
import 'package:shared/api.dart';
import 'package:shared/client.dart';
import 'package:shared/model.dart';
import 'package:shared/time.dart';
import 'package:test/test.dart';

import 'harness.dart';

void main() {
  final harness = TestHarness();
  final manufactured = CalendarDate(2020, 5, 1);

  setUp(() async {
    await harness.startServer();
  });

  tearDown(() async {
    await harness.stopServer();
  });

  group('Garage', () {
    late TwApiClient client;
    late VehicleRecord civic;
    late ScheduleRecord oil;
    late ServiceRecord service;
    setUp(() async {
      client = await harness.login();
      civic = await client.createVehicle(name: 'Civic', manufactureDate: manufactured);
      oil = await client.createSchedule(civic.id, name: 'Oil', intervalDistance: 3000);
      service = await client.createService(civic.id, date: CalendarDate(2021, 5, 1), odometer: 10000);
    });

    test('Empty included list', () async {
      final response = await client.api.fetchCollection(ResourceType.vehicles, query: [Include()]);
      expect(response.included, isEmpty);
    });

    test('Bad request on unknown inclusion', () async {
      await expectLater(
        client.api.fetchCollection(
          ResourceType.vehicles,
          query: [
            Include(['elephants']),
          ],
        ),
        throwsBadRequest,
      );
    });

    test('Include schedules', () async {
      final result = await client.api.fetchCollection(
        ResourceType.vehicles,
        query: [
          Include(['schedules']),
        ],
      );
      expect(result.collection.single.id, civic.id);
      expect(result.included.single.id, oil.id);
    });

    test('Include services', () async {
      final result = await client.api.fetchCollection(
        ResourceType.vehicles,
        query: [
          Include(['services']),
        ],
      );
      expect(result.collection.single.id, civic.id);
      expect(result.included.single.id, service.id);
    });
  });
}

final throwsBadRequest = throwsA(
  isA<RequestFailure>().having(
    (it) => it.rawResponse.httpResponse.statusCode,
    'Status Code',
    StatusCode.badRequest,
  ),
);
