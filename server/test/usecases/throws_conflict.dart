import 'package:json_api/client.dart' show RequestFailure;
import 'package:json_api/document.dart' show ErrorObject, InboundDocument;
import 'package:test/test.dart';

Matcher throwsConflict(String code, String pointer) => throwsA(
  isA<RequestFailure>()
      .having((failure) => failure.rawResponse.httpResponse.statusCode, 'status code', 409)
      .having(
        (failure) {
          final document = failure.rawResponse.document;
          return document == null ? null : InboundDocument(document).errors().single;
        },
        'JSON:API error',
        isA<ErrorObject>()
            .having((error) => error.status, 'status', '409')
            .having((error) => error.code, 'code', code)
            .having((error) => error.title, 'title', isNotEmpty)
            .having((error) => error.detail, 'detail', isNotEmpty)
            .having((error) => error.source.pointer, 'pointer', pointer),
      ),
);
