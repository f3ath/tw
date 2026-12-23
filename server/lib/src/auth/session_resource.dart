import 'package:json_api/document.dart';
import 'package:server/src/auth/session_record.dart';
import 'package:shared/api.dart';

class SessionResource(SessionRecord record) extends Resource {
  this : super(ResourceType.sessions, record.id) {
    relationships['user'] = ToOne(
      record.userId == null ? null : Identifier(ResourceType.users, record.userId!),
    );
  }
}
