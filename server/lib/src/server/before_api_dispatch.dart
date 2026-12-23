import 'package:json_api/document.dart';
import 'package:json_api/server.dart';
import 'package:server/src/auth/request_ext.dart';
import 'package:server/src/auth/session_access_policy.dart';
import 'package:server/src/auth/sessions_dao.dart';
import 'package:server/src/auth/token_hash.dart';
import 'package:server/src/http/responses.dart';
import 'package:shared/resource_id.dart';

PayloadHandler beforeApiDispatch(SessionsDAO sessions) => (request, _) async {
  const policy = SessionAccessPolicy();
  final token = request.httpRequest.sessionToken;
  final session = token == null ? null : await sessions.fetchByTokenHash(tokenHash(token));
  if (!policy.allows(request, session)) return unauthorized();

  final userId = session?.userId;
  if (userId != null) {
    request.httpRequest.userId = userId;
  }

  if (request case CreateResourceRequest(newResource: NewResource(id: final id?))
      when !ResourceId.isValid(id)) {
    return badRequest(OutboundErrorDocument([ErrorObject(title: 'Invalid ID')]));
  }
  return null;
};
