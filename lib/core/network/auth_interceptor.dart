import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_interceptor.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/core/services/secure_storage_service.dart';

/// Attaches the access token and, when the backend says it has expired, spends
/// the refresh token to get a new one and replays the original request.
///
/// This is the whole simulated-JWT story in one class: the 15-minute access
/// token expiry is enforced by the mock backend, and nothing above this layer
/// ever knows a refresh happened. If the refresh itself fails, the session is
/// cleared and [AuthEventBus] tells the app to return to Login.
class AuthInterceptor extends ApiInterceptor {
  final SecureStorageService _storage;
  final AuthEventBus _eventBus;

  AuthInterceptor(this._storage, this._eventBus);

  @override
  Future<ApiRequest> onRequest(ApiRequest request) async {
    final token = _storage.readSync(SecureStorageService.accessToken);
    if (token == null) return request;
    return request.copyWith(
      headers: {...request.headers, 'Authorization': 'Bearer $token'},
    );
  }

  @override
  Future<ApiResponse?> onError(
    ApiException error,
    ApiRequest request,
    RawSend rawSend,
  ) async {
    final isExpired = error is UnauthorizedException &&
        error.code == 'token_expired' &&
        request.path != ApiRoutes.refresh;
    if (!isExpired) return null;

    final refreshToken = _storage.readSync(SecureStorageService.refreshToken);
    if (refreshToken == null) {
      await _clearSession();
      return null;
    }

    try {
      final refreshed = await rawSend(
        ApiRequest(
          method: HttpMethod.post,
          path: ApiRoutes.refresh,
          body: {'refresh_token': refreshToken},
        ),
      );
      final tokens = refreshed.asMap;
      await _persistTokens(tokens);

      return await rawSend(
        request.copyWith(
          headers: {
            ...request.headers,
            'Authorization': 'Bearer ${tokens['access_token']}',
          },
        ),
      );
    } on ApiException {
      // The refresh token is gone or expired too — this session is over.
      await _clearSession();
      return null;
    }
  }

  Future<void> _persistTokens(Map<String, dynamic> tokens) async {
    final expiresAt = DateTime.now().add(
      Duration(seconds: tokens['access_token_expires_in_seconds'] as int),
    );
    await _storage.write(
      SecureStorageService.accessToken,
      tokens['access_token'] as String,
    );
    await _storage.write(
      SecureStorageService.accessTokenExpiresAt,
      expiresAt.millisecondsSinceEpoch.toString(),
    );
    final refresh = tokens['refresh_token'] as String?;
    if (refresh != null) {
      await _storage.write(SecureStorageService.refreshToken, refresh);
    }
  }

  Future<void> _clearSession() async {
    await _storage.delete(SecureStorageService.accessToken);
    await _storage.delete(SecureStorageService.refreshToken);
    await _storage.delete(SecureStorageService.accessTokenExpiresAt);
    await _storage.delete(SecureStorageService.refreshTokenExpiresAt);
    await _storage.delete(SecureStorageService.sessionUser);
    _eventBus.notifySessionExpired();
  }
}
