/// The failure vocabulary the whole app speaks.
///
/// Every data source throws one of these, whether the bytes came from a mock
/// asset or (one day) an HTTP socket. Nothing above the data layer knows which.
/// BLoCs map these to states; widgets map them to copy via `ErrorPresenter`.
sealed class ApiException implements Exception {
  /// Developer-facing detail. Never rendered raw to a user.
  final String message;

  /// The HTTP-style status this failure would have carried.
  final int? statusCode;

  /// Machine-readable discriminator, e.g. `token_expired`.
  final String? code;

  const ApiException(this.message, {this.statusCode, this.code});

  @override
  String toString() => '$runtimeType($statusCode, $message)';
}

/// No connectivity. Repositories treat this as "serve the cache if we have one".
class NetworkException extends ApiException {
  const NetworkException([super.message = 'No internet connection'])
      : super(code: 'offline');
}

/// The request was sent but nothing came back in time.
class RequestTimeoutException extends ApiException {
  const RequestTimeoutException([super.message = 'The request timed out'])
      : super(statusCode: 408, code: 'timeout');
}

/// Missing, invalid or expired credentials. `token_expired` is the one the
/// auth interceptor recovers from by refreshing.
class UnauthorizedException extends ApiException {
  const UnauthorizedException(super.message, {super.code})
      : super(statusCode: 401);
}

/// Authenticated, but not allowed — a member attempting an admin-only action.
class ForbiddenException extends ApiException {
  const ForbiddenException(super.message)
      : super(statusCode: 403, code: 'forbidden');
}

class NotFoundException extends ApiException {
  const NotFoundException(super.message)
      : super(statusCode: 404, code: 'not_found');
}

/// Field-level rejection from the server. [fieldErrors] is keyed by the field
/// name so a form can attach each message to its own input.
class ValidationException extends ApiException {
  final Map<String, String> fieldErrors;

  const ValidationException(
    super.message, {
    this.fieldErrors = const {},
  }) : super(statusCode: 422, code: 'validation_failed');
}

class ServerException extends ApiException {
  const ServerException([super.message = 'Something went wrong on the server'])
      : super(statusCode: 500, code: 'server_error');
}

/// Anything that escaped the layers below without being classified.
class UnknownApiException extends ApiException {
  const UnknownApiException(super.message) : super(code: 'unknown');
}

/// Wraps a non-[ApiException] error so callers only ever handle one family.
ApiException toApiException(Object error) => error is ApiException
    ? error
    : UnknownApiException(error.toString());
