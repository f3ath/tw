import 'package:uuid/uuid.dart';

abstract final class ResourceId {
  static const _uuid = Uuid();
  static const _uuidVersion = '4';
  static const _uuidVersionIndex = 14;

  static String generate() => _uuid.v4();

  static bool isValid(String id) =>
      Uuid.isValidUUID(fromString: id) && id[_uuidVersionIndex] == _uuidVersion;
}
