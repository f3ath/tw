import 'package:app/app/user_repo.dart';
import 'package:shared/model.dart';

class InMemoryUserRepo(User initialUser) implements UserRepo {
  User _user = initialUser;

  User get user => _user;

  @override
  Future<User> update(String id, {required bool sampleGaragePromptDisabled}) async {
    if (id != _user.id) throw StateError('User not found');
    _user = User(
      id,
      name: _user.name,
      email: _user.email,
      sampleGaragePromptDisabled: sampleGaragePromptDisabled,
    );
    return _user;
  }
}
