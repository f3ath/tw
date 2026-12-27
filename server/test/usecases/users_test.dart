import 'package:http_interop/http_interop.dart';
import 'package:json_api/routing.dart';
import 'package:shared/api.dart' show ErrorCode, ResourceType, TwApiClient;
import 'package:shared/records.dart';
import 'package:shared/resource_id.dart';
import 'package:test/test.dart';

import 'harness.dart';
import 'throws_conflict.dart';

void main() {
  final harness = TestHarness();

  setUp(harness.startServer);
  tearDown(harness.stopServer);

  test('new accounts allow the sample garage prompt by default', () async {
    final client = await harness.login();
    final user = await client.fetchCurrentUser();

    expect(user!.sampleGaragePromptDisabled, isFalse);
  });

  test('the sample garage opt-out persists across logins and can be reversed', () async {
    final client = await harness.login();
    final user = (await client.fetchCurrentUser())!;

    final updated = await client.updateUser(user.id, sampleGaragePromptDisabled: true);
    expect(updated.id, user.id);
    expect(updated.sampleGaragePromptDisabled, isTrue);

    final nextLogin = await harness.login(email: user.email);
    expect((await nextLogin.fetchCurrentUser())!.sampleGaragePromptDisabled, isTrue);

    await nextLogin.updateUser(user.id, sampleGaragePromptDisabled: false);
    expect((await client.fetchCurrentUser())!.sampleGaragePromptDisabled, isFalse);
  });

  test("users cannot update another account's sample garage preference", () async {
    final first = await harness.login();
    final second = await harness.login();
    final secondUser = (await second.fetchCurrentUser())!;

    await expectLater(
      first.updateUser(secondUser.id, sampleGaragePromptDisabled: true),
      throwsStatusCode(404),
    );
    expect((await second.fetchCurrentUser())!.sampleGaragePromptDisabled, isFalse);
  });

  test('the current alias is not a user ID for updates', () async {
    final client = await harness.login();

    await expectLater(
      client.updateUser('current', sampleGaragePromptDisabled: true),
      throwsStatusCode(404),
    );
  });

  TwApiClient targetUser(TwApiClient client, String userId) => TwApiClient(
    StandardUriDesign(Uri(path: '/api/v0')),
    (request) => harness.handler(
      Request(
        request.method,
        request.uri.resolve('../${ResourceType.users}/$userId'),
        request.body,
        request.headers,
      ),
    ),
  )..token = client.token;

  test('user updates reject a body ID that differs from the URL', () async {
    final client = await harness.login();
    final user = (await client.fetchCurrentUser())!;
    final mismatched = targetUser(client, user.id);

    await expectLater(
      mismatched.updateUser(ResourceId.generate(), sampleGaragePromptDisabled: true),
      throwsConflict(ErrorCode.resourceIdMismatch, '/data/id'),
    );
    expect((await client.fetchCurrentUser())!.sampleGaragePromptDisabled, isFalse);
  });

  test('user updates reject a body type that differs from the URL', () async {
    final client = await harness.login();
    final user = (await client.fetchCurrentUser())!;
    final mismatched = targetUser(client, user.id);

    await expectLater(
      mismatched.updateVehicle(user.id),
      throwsConflict(ErrorCode.resourceTypeMismatch, '/data/type'),
    );
  });

  test('updating the sample garage preference requires a signed-in session', () async {
    final client = harness.newClient();
    final id = ResourceId.generate();
    Future<UserRecord> update() => client.updateUser(id, sampleGaragePromptDisabled: true);

    await expectLater(update(), throwsStatusCode(401));
    await client.createSession();
    await expectLater(update(), throwsStatusCode(401));
  });
}
