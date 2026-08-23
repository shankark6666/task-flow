import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_request.dart';

/// A hook around every request, in the shape Dio's interceptors take, so the
/// concerns that belong to the transport — attaching credentials, recovering
/// from a 401 — stay out of the repositories.
abstract class ApiInterceptor {
  const ApiInterceptor();

  /// Last chance to rewrite the request before it is dispatched.
  Future<ApiRequest> onRequest(ApiRequest request) async => request;

  /// Return a response to swallow the error and resolve the call; return null
  /// to let it propagate. [rawSend] bypasses the chain, so a retry here does
  /// not loop back through this same interceptor.
  Future<ApiResponse?> onError(
    ApiException error,
    ApiRequest request,
    RawSend rawSend,
  ) async =>
      null;
}
