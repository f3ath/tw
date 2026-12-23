import 'dart:math';

import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';
import 'package:server/src/auth/request_ext.dart';
import 'package:server/src/auth/token_hash.dart';
import 'package:server/src/auth/session_resource.dart';
import 'package:server/src/auth/session_record.dart';
import 'package:server/src/auth/sessions_dao.dart';
import 'package:server/src/auth/oauth/oauth.dart';
import 'package:server/src/http/responses.dart';
import 'package:server/src/users/user_resource.dart';
import 'package:server/src/users/users_dao.dart';
import 'package:server/src/json_api/base_controller.dart';

class SessionsController(
  final OAuth _googleOAuth,
  final SessionsDAO _sessionsDAO,
  final UsersDAO _usersDAO,
  final UriBuilder _uriFor,
) extends BaseController {
  @override
  Future<Response> fetchCollection(Request request, Target target) async {
    final sessions = await _sessionsDAO.fetchByUserId(request.userId);
    return ok(OutboundDataDocument.collection(sessions.map(SessionResource.new)));
  }

  @override
  Future<Response> createResource(
    Request request,
    CollectionTarget target,
    NewResource newResource,
  ) async {
    final token = _newSessionToken();
    final session = await _sessionsDAO.create(tokenHash: tokenHash(token));
    final redirect = _googleOAuth.startAuthentication(session.nonce!).toString();
    return created(
      OutboundDataDocument.resource(
        SessionResource(session)..attributes.addAll({'redirect': redirect, 'token': token}),
      ),
      _uriFor(ResourceTarget(target.type, session.id)).toString(),
    );
  }

  @override
  Future<Response> deleteResource(Request request, ResourceTarget target) async {
    if (target.id == 'current') {
      final token = request.sessionToken;
      if (token == null) return unauthorized();
      final session = await _sessionsDAO.fetchByTokenHash(tokenHash(token));
      if (session == null) return notFound();
      await _sessionsDAO.delete(id: session.id, userId: request.userId);
      return noContent();
    }
    if (!await _sessionsDAO.delete(id: target.id, userId: request.userId)) {
      return notFound();
    }
    return noContent();
  }

  @override
  Future<Response> fetchResource(Request request, ResourceTarget target) async {
    final session = await _fetchAccessibleSession(request, target.id);
    if (session == null) return notFound();
    return ok(OutboundDataDocument.resource(SessionResource(session)));
  }

  @override
  Future<Response> fetchRelated(Request request, RelatedTarget target) async {
    if (target.relationship != 'user') return notFound();
    final session = await _fetchAccessibleSession(request, target.id);
    if (session == null) return notFound();
    final userId = session.userId;
    if (userId == null) return ok(OutboundDataDocument.resource(null));
    final user = await _usersDAO.fetch(userId);
    if (user == null) return notFound();
    return ok(OutboundDataDocument.resource(UserResource(user)));
  }

  Future<SessionRecord?> _fetchAccessibleSession(Request request, String id) async {
    final token = request.sessionToken;
    if (id == 'current') {
      if (token == null) return null;
      return await _sessionsDAO.fetchByTokenHash(tokenHash(token));
    }
    final session = await _sessionsDAO.fetch(id);
    if (session == null) return null;
    if (token != null && session.tokenHash == tokenHash(token)) {
      return session;
    }
    if (session.userId != null && session.userId == request.userId) return session;
    return null;
  }
}

String _newSessionToken() {
  const charset = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  const length = 64;

  return String.fromCharCodes(
    List<int>.generate(length, (_) => charset.codeUnitAt(Random.secure().nextInt(charset.length))),
  );
}
