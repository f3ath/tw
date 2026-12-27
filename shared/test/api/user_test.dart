import 'package:json_api/document.dart';
import 'package:shared/api.dart';
import 'package:test/test.dart';

void main() {
  test('reads the sample garage opt-out and supports users without the preference', () {
    final resource = Resource(ResourceType.users, 'user-id')
      ..attributes.addAll({'name': 'Alex', 'email': 'alex@example.com'});

    expect(resource.toUserRecord().sampleGaragePromptDisabled, isFalse);

    resource.attributes['sample_garage_prompt_disabled'] = true;
    expect(resource.toUserRecord().sampleGaragePromptDisabled, isTrue);
  });
}
