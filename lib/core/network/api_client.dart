import 'package:task_flow/core/network/api_request.dart';

/// What every data source depends on. One method, one shape of failure
/// ([ApiException]); the transport underneath is an implementation detail.
abstract class ApiClient {
  Future<ApiResponse> send(ApiRequest request);
}

/// Sends a request without running the interceptor chain again. Interceptors
/// receive one so they can refresh a token or retry without recursing.
typedef RawSend = Future<ApiResponse> Function(ApiRequest request);
