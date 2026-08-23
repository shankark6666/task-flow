import 'package:task_flow/core/connectivity/connectivity_service.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/mock/mock_backend.dart';
import 'package:task_flow/core/mock/mock_config_service.dart';
import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_interceptor.dart';
import 'package:task_flow/core/network/api_request.dart';

/// Stands in for Dio.
///
/// It runs the same pipeline a real client would — interceptors, transport,
/// error recovery — and only the transport is fake: instead of a socket, the
/// request is routed into [MockBackend], which owns the data and the rules.
/// That seam is the point of the whole design: replacing this class with a
/// Dio-backed one leaves every data source, repository, use case and BLoC
/// untouched.
class MockApiClient implements ApiClient {
  final MockBackend _backend;
  final MockConfigService _config;
  final ConnectivityService _connectivity;
  final List<ApiInterceptor> _interceptors;

  MockApiClient(
    this._backend,
    this._config,
    this._connectivity, {
    List<ApiInterceptor> interceptors = const [],
  }) : _interceptors = interceptors;

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    var outgoing = request;
    for (final interceptor in _interceptors) {
      outgoing = await interceptor.onRequest(outgoing);
    }

    try {
      return await _dispatch(outgoing);
    } on ApiException catch (error) {
      for (final interceptor in _interceptors) {
        final recovered = await interceptor.onError(error, outgoing, _dispatch);
        if (recovered != null) return recovered;
      }
      rethrow;
    }
  }

  /// The transport itself: refuse when offline, wait like a real network would,
  /// honour any forced failure, then let the backend answer.
  Future<ApiResponse> _dispatch(ApiRequest request) async {
    if (!_connectivity.isOnline) {
      throw const NetworkException();
    }

    final delay = _config.nextDelay;
    if (delay > Duration.zero) await Future<void>.delayed(delay);

    _throwIfFailureForced();

    return _backend.handle(request);
  }

  void _throwIfFailureForced() {
    switch (_config.forcedFailure) {
      case SimulatedFailure.none:
        return;
      case SimulatedFailure.timeout:
        throw const RequestTimeoutException(
          'Simulated timeout (debug panel)',
        );
      case SimulatedFailure.serverError:
        throw const ServerException('Simulated server error (debug panel)');
      case SimulatedFailure.notFound:
        throw const NotFoundException(
          'Simulated 404 — the resource could not be found',
        );
      case SimulatedFailure.validation:
        throw const ValidationException(
          'Simulated validation error (debug panel)',
          fieldErrors: {'title': 'This value was rejected by the server'},
        );
    }
  }
}
