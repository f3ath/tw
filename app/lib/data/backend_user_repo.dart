import 'package:app/app/user_repo.dart';
import 'package:shared/api.dart';

class BackendUserRepo(final TwApiClient _client) implements UserRepo {
  @override
  Future<User> update(String id, {required bool sampleGaragePromptDisabled}) =>
      _client.updateUser(id, sampleGaragePromptDisabled: sampleGaragePromptDisabled);
}
