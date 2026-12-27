import 'package:shared/records.dart';

/// Outbound port to call server API
abstract interface class AuthApi {
  Future<UserRecord?> restoreSession();

  Future<void> saveSession();

  /// Calls the API and starts authentication. Returns the OAuth URI to finish login.
  Future<Uri> startLogin();

  Future<void> logout();

  Future<UserRecord?> getCurrentUser();
}
