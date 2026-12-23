import 'package:shared/model.dart';

abstract interface class UserRepo {
  Future<User> update(String id, {required bool sampleGaragePromptDisabled});
}
