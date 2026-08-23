import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';

abstract class AuthRepository {
  /// True when a refresh token is present and unexpired — the cheap, synchronous
  /// check the router guard needs before it decides which screen to build.
  bool get hasStoredSession;

  Future<AuthSession> login({required String email, required String password});

  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
  });

  /// The session behind the stored tokens, or null when there is nothing to
  /// restore. Never throws for "not signed in".
  Future<AuthSession?> restoreSession();

  Future<void> logout();

  /// Debug-only: replaces the stored access token with an expired one so the
  /// next request exercises the refresh flow.
  Future<void> expireAccessToken();
}
