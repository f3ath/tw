part of '../tw_api_client.dart';

extension UsersApi on TwApiClient {
  Future<User?> fetchCurrentUser() async {
    if (token == null) {
      throw StateError('Unauthenticated');
    }
    final resource = (await _jsonApi.fetchRelatedResource(
      ResourceType.sessions,
      'current',
      'user',
    )).resource;
    return resource?.toUser();
  }
}
