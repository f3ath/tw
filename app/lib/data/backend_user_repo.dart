import 'package:app/app/user_repo.dart';
import 'package:shared/api.dart' show TwApiClient;
import 'package:shared/records.dart';

class BackendUserRepo(final TwApiClient _client) implements UserRepo {
  @override
  Future<UserRecord> update(String id, {required bool sampleGaragePromptDisabled}) =>
      _client.updateUser(id, sampleGaragePromptDisabled: sampleGaragePromptDisabled);
}
