import 'package:shared/api.dart';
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
}
