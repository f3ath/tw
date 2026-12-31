import 'dart:convert';

import 'package:app/data/auth/api_client_adapter.dart';
import 'package:app/data/auth/backend_auth_service.dart';
import 'package:app/data/auth/login_window.dart';
import 'package:app/data/backend_vehicle_repo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:http_interop_http/http_interop_http.dart';
import 'package:json_api/client.dart' show RequestFailure;
import 'package:json_api/routing.dart';
import 'package:shared/cache.dart';
import 'package:shared/client.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final baseUri = Uri.parse('https://example.test/api/v0');
  late Map<String, String> stored;
  late SessionBackend backend;
  setUp(() {
    stored = {};
    backend = SessionBackend();
  });

  TwApiClient createClient(MockClient httpClient) {
    addTearDown(httpClient.close);
    return TwApiClient(StandardUriDesign(baseUri), httpClient.sendInterop);
  }

  ApiClientAdapter createAdapter(TwApiClient client, void Function() onLogout) => ApiClientAdapter(
    client,
    onLogout: onLogout,
    preferences: PreferencesStub(stored),
    baseUri: baseUri,
  );

  BackendAuthService openApp() => BackendAuthService(
    authApi: createAdapter(createClient(MockClient(backend.send)), () {}),
    newWindow: LoginWindowStub.new,
  );

  test('a completed login can be restored by a fresh app instance', () async {
    final user = await openApp().login();

    final restoredUser = await openApp().restoreSession();

    expect(restoredUser?.id, user.id);
  });

  test('a rejected session is discarded', () async {
    await openApp().login();
    backend.userStatus = 401;
    expect(await openApp().restoreSession(), isNull);

    backend.userStatus = 200;
    expect(await openApp().restoreSession(), isNull);
  });

  test('a temporary verification failure leaves the session available for retry', () async {
    await openApp().login();
    final restartedApp = openApp();
    backend.userStatus = 503;
    await expectLater(restartedApp.restoreSession(), throwsA(isA<RequestFailure>()));

    backend.userStatus = 200;
    expect(await restartedApp.restoreSession(), isNotNull);
  });

  test('logout clears the garage and other cached values', () async {
    final httpClient = MockClient((request) async {
      if (request.url.path != '/api/v0/vehicles') return backend.send(request);
      final first = switch (request.headers['authorization']) {
        'Bearer session-token' => true,
        'Bearer second-session' => false,
        _ => fail('Unexpected session'),
      };
      return http.Response(
        jsonEncode({
          'data': [
            if (first)
              {
                'type': 'vehicles',
                'id': 'first-car',
                'attributes': {
                  'name': 'Civic',
                  'manufacture_date': '2020-01-01',
                  'mileage_unit': 'mi',
                },
              },
          ],
        }),
        200,
        headers: {'content-type': 'application/vnd.api+json'},
      );
    });
    final client = createClient(httpClient);
    final cache = MemoryCache();
    final vehicles = BackendVehicleRepo(client, cache);
    final auth = createAdapter(client, cache.clear);

    await auth.startLogin();
    expect((await vehicles.listVehicles()).single.name, 'Civic');
    cache.write('untagged', 'old');
    await auth.logout();
    client.token = 'second-session';
    expect(await vehicles.listVehicles(), isEmpty);
    expect(await cache.read('untagged', () async => 'fresh'), 'fresh');
  });

  test('onLogout runs once even when revocation fails', () async {
    final httpClient = MockClient(backend.send);
    final client = createClient(httpClient);
    var calls = 0;
    final auth = createAdapter(client, () => calls++);
    await auth.startLogin();
    backend.revokeStatus = 503;

    await expectLater(auth.logout(), throwsA(isA<RequestFailure>()));
    expect(calls, 1);
  });

  test('logout clears the saved session even when revocation fails', () async {
    final app = openApp();
    await app.login();
    backend.revokeStatus = 503;
    await expectLater(app.logout(), throwsA(isA<RequestFailure>()));

    expect(await openApp().restoreSession(), isNull);
  });
}

class PreferencesStub(final Map<String, String> _stored)
    extends Fake
    implements SharedPreferencesAsync {
  @override
  Future<String?> getString(String key) async => _stored[key];

  @override
  Future<void> setString(String key, String value) async {
    _stored[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _stored.remove(key);
  }
}

class LoginWindowStub implements LoginWindow {
  @override
  bool get isClosed => false;

  @override
  Future<void> navigate(Uri uri) async {}

  @override
  void close() {}
}

class SessionBackend {
  int userStatus = 200;
  int revokeStatus = 204;

  Future<http.Response> send(http.Request request) async {
    if (request.method == 'POST' && request.url.path == '/api/v0/sessions') {
      return _resource(201, 'sessions', 'session-id', {
        'token': 'session-token',
        'redirect': 'https://example.test/oauth',
      });
    }
    expect(request.headers['authorization'], 'Bearer session-token');
    return switch ((request.method, request.url.path)) {
      ('GET', '/api/v0/sessions/current/user') =>
        userStatus == 200
            ? _resource(200, 'users', 'user-id', {
                'name': 'User Name',
                'email': 'user@example.test',
              })
            : http.Response('', userStatus),
      ('DELETE', '/api/v0/sessions/current') => http.Response('', revokeStatus),
      _ => throw StateError('Unexpected request ${request.method} ${request.url}'),
    };
  }

  http.Response _resource(int status, String type, String id, Map<String, String> attributes) =>
      http.Response(
        jsonEncode({
          'data': {'type': type, 'id': id, 'attributes': attributes},
        }),
        status,
        headers: {'content-type': 'application/vnd.api+json'},
      );
}
