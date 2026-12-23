import 'package:http_interop/http_interop.dart';
import 'package:http_interop_middleware/http_interop_middleware.dart';
import 'package:json_api/document.dart';
import 'package:json_api/routing.dart';
import 'package:json_api/server.dart';
import 'package:server/src/log/log.dart';

Handler jsonApiHandler({
  required UriDesign uriDesign,
  required Map<String, Controller> controllers,
  required PayloadHandler beforeDispatch,
  required Log log,
}) {
  final dispatch = router(
    getTarget: (request) => uriDesign.target(request.uri),
    getController: (_, target) => controllers[target.type],
    beforeDispatch: beforeDispatch,
  );
  final handleErrors = errorConverter(
    onError: (error, stackTrace) async =>
        internalServerError(OutboundErrorDocument([ErrorObject(title: 'Internal Server Error')])),
  );
  final logErrors = middleware(
    onError: (error, stackTrace, request) async {
      log.error(
        'Request ${request.context['request_id']} failed!',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    },
  );
  return handleErrors(corsMiddleware(logErrors(dispatch)));
}
