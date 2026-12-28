import 'package:http_interop/http_interop.dart';
import 'package:json_api/document.dart';
import 'package:json_api/http.dart';
import 'package:json_api/server.dart';
import 'package:shared/api.dart';

OutboundErrorDocument errorDocument(
  int status, {
  required String code,
  required String title,
  required String detail,
  required String pointer,
}) => OutboundErrorDocument([
  ErrorObject(
    status: status.toString(),
    code: code,
    title: title,
    detail: detail,
    source: .new(pointer: pointer),
  ),
]);

Response conflictResponse({
  required String code,
  required String title,
  required String detail,
  required String pointer,
}) => conflict(
  errorDocument(StatusCode.conflict, code: code, title: title, detail: detail, pointer: pointer),
);

Response invalidResourceId() => badRequest(
  errorDocument(
    StatusCode.badRequest,
    code: ErrorCode.invalidResourceId,
    title: 'Invalid resource ID',
    detail: 'The resource ID must be a valid UUID v4.',
    pointer: '/data/id',
  ),
);

Response resourceTypeMismatch() => conflictResponse(
  code: ErrorCode.resourceTypeMismatch,
  title: 'Resource type mismatch',
  detail: 'The resource type must match the type in the request URL.',
  pointer: '/data/type',
);

Response resourceIdMismatch() => conflictResponse(
  code: ErrorCode.resourceIdMismatch,
  title: 'Resource ID mismatch',
  detail: 'The resource ID must match the ID in the request URL.',
  pointer: '/data/id',
);

Response duplicateResourceIdConflict(String code, String resource) => conflictResponse(
  code: code,
  title: 'Duplicate $resource ID',
  detail: 'This $resource ID is already in use. Use a different ID for a new $resource.',
  pointer: '/data/id',
);
