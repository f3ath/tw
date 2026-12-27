import 'package:shared/records.dart';

abstract interface class UserRepo {
  Future<UserRecord> update(String id, {required bool sampleGaragePromptDisabled});
}
