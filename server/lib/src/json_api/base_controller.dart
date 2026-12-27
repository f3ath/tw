import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';
import 'package:server/src/json_api/errors.dart';

abstract class BaseController() implements Controller {
  Response duplicateResourceIdConflict(String code, String resource) => conflictResponse(
    code: code,
    title: 'Duplicate $resource ID',
    detail: 'This $resource ID is already in use. Use a different ID for a new $resource.',
    pointer: '/data/id',
  );

  @override
  Future<Response> addMany(Request request, RelationshipTarget target, ToMany rel) {
    throw UnimplementedError();
  }

  @override
  Future<Response> createResource(
    Request request,
    CollectionTarget target,
    NewResource newResource,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<Response> deleteMany(Request request, RelationshipTarget target, ToMany rel) {
    throw UnimplementedError();
  }

  @override
  Future<Response> deleteResource(Request request, ResourceTarget target) {
    throw UnimplementedError();
  }

  @override
  Future<Response> fetchCollection(Request request, CollectionTarget target) {
    throw UnimplementedError();
  }

  @override
  Future<Response> fetchRelated(Request request, RelatedTarget target) {
    throw UnimplementedError();
  }

  @override
  Future<Response> fetchRelationship(Request rq, RelationshipTarget target) {
    throw UnimplementedError();
  }

  @override
  Future<Response> fetchResource(Request request, ResourceTarget target) {
    throw UnimplementedError();
  }

  @override
  Future<Response> replaceRelationship(
    Request request,
    RelationshipTarget target,
    Relationship rel,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<Response> updateResource(Request request, ResourceTarget target, Resource resource) {
    throw UnimplementedError();
  }
}
