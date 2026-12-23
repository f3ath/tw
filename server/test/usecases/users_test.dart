import 'package:http_interop/http_interop.dart';
import 'package:json_api/routing.dart';
import 'package:shared/api.dart';
import 'package:shared/resource_id.dart';
import 'package:test/test.dart';

import 'harness.dart';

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

  test('user updates reject a body ID that differs from the URL', () async {
    final client = await harness.login();
    final user = (await client.fetchCurrentUser())!;
    final mismatched = TwApiClient(
      StandardUriDesign(Uri(path: '/api/v0')),
      (request) => harness.handler(
        Request(request.method, request.uri.resolve(user.id), request.body, request.headers),
      ),
    )..token = client.token;

    await expectLater(
      mismatched.updateUser(ResourceId.generate(), sampleGaragePromptDisabled: true),
      throwsStatusCode(409),
    );
    expect((await client.fetchCurrentUser())!.sampleGaragePromptDisabled, isFalse);
  });

  test('updating the sample garage preference requires a signed-in session', () async {
    final client = harness.newClient();
    final id = ResourceId.generate();
    Future<User> update() => client.updateUser(id, sampleGaragePromptDisabled: true);

    await expectLater(update(), throwsStatusCode(401));
    await client.createSession();
    await expectLater(update(), throwsStatusCode(401));
  });
}
