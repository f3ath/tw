import 'package:app/app/user_repo.dart';
import 'package:shared/records.dart';

class InMemoryUserRepo(UserRecord initialUser) implements UserRepo {
  UserRecord _user = initialUser;

  UserRecord get user => _user;

  @override
  Future<UserRecord> update(String id, {required bool sampleGaragePromptDisabled}) async {
    if (id != _user.id) throw StateError('User not found');
    _user = UserRecord(
      id,
      name: _user.name,
      email: _user.email,
      sampleGaragePromptDisabled: sampleGaragePromptDisabled,
    );
    return _user;
  }
}
