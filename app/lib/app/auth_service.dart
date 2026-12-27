import 'package:shared/records.dart';

/// Authentication handling
abstract interface class AuthService {
  Future<UserRecord?> restoreSession();

  Future<UserRecord> login({Duration pollInterval, Duration pollTimeout});

  Future<void> logout();
}
