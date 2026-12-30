import 'package:shared/model.dart';

abstract interface class UserRepo {
  Future<UserRecord> update(String id, {required bool sampleGaragePromptDisabled});
}
