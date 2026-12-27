import 'package:json_api/document.dart';
import 'package:json_api/server.dart';
import 'package:server/src/auth/request_ext.dart';
import 'package:server/src/auth/session_access_policy.dart';
import 'package:server/src/auth/sessions_dao.dart';
import 'package:server/src/auth/token_hash.dart';
import 'package:server/src/http/responses.dart';
import 'package:server/src/json_api/errors.dart';
import 'package:shared/resource_id.dart';

PayloadHandler beforeApiDispatch(SessionsDAO sessions) => (request, _) async {
  if (request case UpdateResourceRequest(target: final target, resource: final resource)) {
    if (target.type != resource.type) return resourceTypeMismatch();
    if (target.id != resource.id) return resourceIdMismatch();
  }
  if (request case CreateResourceRequest(
    target: final target,
    newResource: NewResource(type: final type, id: final id),
  )) {
    if (target.type != type) return resourceTypeMismatch();
    if (id != null && !ResourceId.isValid(id)) return invalidResourceId();
  }

  const policy = SessionAccessPolicy();
  final token = request.httpRequest.sessionToken;
  final session = token == null ? null : await sessions.fetchByTokenHash(tokenHash(token));
  if (!policy.allows(request, session)) return unauthorized();

  final userId = session?.userId;
  if (userId != null) {
    request.httpRequest.userId = userId;
  }

  return null;
};
