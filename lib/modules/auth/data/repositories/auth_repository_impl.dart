import 'dart:convert';

import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/mock/mock_token.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';
import 'package:task_flow/modules/auth/data/models/auth_request_models.dart';
import 'package:task_flow/modules/auth/data/models/auth_response_model.dart';
import 'package:task_flow/modules/auth/data/sources/remote/auth_api.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/domain/repositories/auth_repository.dart';

/// Owns the session: exchanges credentials for tokens, keeps them in secure
/// storage, and hands the rest of the app an identity with no tokens attached.
///
/// Passwords are used to build one request and are never written anywhere.
/// Tokens are never logged, and never leave this class except through the
/// interceptor that attaches them.
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final SecureStorageService _storage;

  AuthRepositoryImpl(this._remote, this._storage);

  @override
  bool get hasStoredSession {
    final refresh = _storage.readSync(SecureStorageService.refreshToken);
    final token = MockToken.tryParse(refresh);
    return token != null && !token.isExpired;
  }

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final response = await _remote.login(
      LoginRequest(email: email.trim(), password: password),
    );
    await _persist(response);
    return response.toSession();
  }

  @override
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _remote.register(
      RegisterRequest(name: name.trim(), email: email.trim(), password: password),
    );
    await _persist(response);
    return response.toSession();
  }

  @override
  Future<AuthSession?> restoreSession() async {
    if (!hasStoredSession) {
      await logout();
      return null;
    }
    final cached = _storage.readSync(SecureStorageService.sessionUser);
    if (cached == null) return null;
    try {
      return SessionIdentityModel.fromJson(
        jsonDecode(cached) as Map<String, dynamic>,
      ).toSession();
    } on FormatException {
      await logout();
      return null;
    }
  }

  @override
  Future<void> logout() async {
    await _storage.delete(SecureStorageService.accessToken);
    await _storage.delete(SecureStorageService.refreshToken);
    await _storage.delete(SecureStorageService.accessTokenExpiresAt);
    await _storage.delete(SecureStorageService.refreshTokenExpiresAt);
    await _storage.delete(SecureStorageService.sessionUser);
  }

  @override
  Future<void> expireAccessToken() async {
    final tokens = await _remote.expireAccessToken();
    await _writeTokens(tokens);
  }

  Future<void> _persist(AuthResponseModel response) async {
    await _writeTokens(response.tokens);
    await _storage.write(
      SecureStorageService.sessionUser,
      jsonEncode(
        SessionIdentityModel(
          user: response.user,
          organization: response.organization,
          role: response.role,
        ).toJson(),
      ),
    );
  }

  Future<void> _writeTokens(TokenPairModel tokens) async {
    await _storage.write(
      SecureStorageService.accessToken,
      tokens.accessToken,
    );
    await _storage.write(
      SecureStorageService.refreshToken,
      tokens.refreshToken,
    );
    await _storage.write(
      SecureStorageService.accessTokenExpiresAt,
      tokens.accessTokenExpiresAt.millisecondsSinceEpoch.toString(),
    );
    await _storage.write(
      SecureStorageService.refreshTokenExpiresAt,
      tokens.refreshTokenExpiresAt.millisecondsSinceEpoch.toString(),
    );
  }
}

/// Thrown when a caller asks for a session-scoped operation with no session.
/// Kept in the auth module because it is an auth concept, not a transport one.
class MissingSessionException extends UnauthorizedException {
  const MissingSessionException()
      : super('You need to sign in to continue', code: 'no_session');
}
