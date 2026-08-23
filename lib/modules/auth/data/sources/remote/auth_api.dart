import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/modules/auth/data/models/auth_request_models.dart';
import 'package:task_flow/modules/auth/data/models/auth_response_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthResponseModel> login(LoginRequest request);
  Future<AuthResponseModel> register(RegisterRequest request);
  Future<AuthResponseModel> me();

  /// Debug-only: asks the backend for an access token that is already expired,
  /// so the refresh path can be demonstrated without waiting out the real
  /// 15-minute lifetime.
  Future<TokenPairModel> expireAccessToken();
}

class AuthApi implements AuthRemoteDataSource {
  final ApiClient _client;

  AuthApi(this._client);

  @override
  Future<AuthResponseModel> login(LoginRequest request) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.post,
        path: ApiRoutes.login,
        body: request.toJson(),
      ),
    );
    return AuthResponseModel.fromJson(response.asMap);
  }

  @override
  Future<AuthResponseModel> register(RegisterRequest request) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.post,
        path: ApiRoutes.register,
        body: request.toJson(),
      ),
    );
    return AuthResponseModel.fromJson(response.asMap);
  }

  @override
  Future<AuthResponseModel> me() async {
    final response = await _client.send(
      const ApiRequest(method: HttpMethod.get, path: ApiRoutes.me),
    );
    return AuthResponseModel.fromJson(response.asMap);
  }

  @override
  Future<TokenPairModel> expireAccessToken() async {
    final response = await _client.send(
      const ApiRequest(method: HttpMethod.post, path: '/auth/debug/expire'),
    );
    return TokenPairModel.fromJson(response.asMap);
  }
}
