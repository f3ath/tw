import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';
import 'package:server/src/auth/request_ext.dart';
import 'package:server/src/json_api/base_controller.dart';
import 'package:server/src/users/user_resource.dart';
import 'package:server/src/users/users_dao.dart';

class UsersController(final UsersDAO _users) extends BaseController {
  @override
  Future<Response> updateResource(Request request, ResourceTarget target, Resource resource) async {
    final userId = request.userId;
    if (target.id != userId) return notFound();
    if (resource.type != target.type || resource.id != target.id) return conflict();

    if (resource.relationships.isNotEmpty || resource.attributes.length != 1) return badRequest();
    final disabled = resource.attributes['sample_garage_prompt_disabled'];
    if (disabled is! bool) return badRequest();

    final user = await _users.updatePreferences(userId, sampleGaragePromptDisabled: disabled);
    if (user == null) return notFound();
    return ok(OutboundDataDocument.resource(UserResource(user)));
  }
}
