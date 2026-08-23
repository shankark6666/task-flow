import 'package:task_flow/core/error/api_exception.dart';

/// The single place raw failures become sentences a user should read.
///
/// Kept out of the widgets so the copy is testable and consistent: every
/// screen that shows an error shows the same wording for the same cause.
class ErrorPresenter {
  const ErrorPresenter._();

  static String message(Object error) => switch (error) {
        NetworkException() =>
          "You're offline. Showing what we have — reconnect to refresh.",
        RequestTimeoutException() =>
          'The request took too long. Check your connection and try again.',
        // A rejected login and a dead session are both 401s, and telling
        // someone their session expired when they simply mistyped a password
        // sends them looking for a problem that is not there.
        UnauthorizedException(:final code, :final message)
            when code == 'invalid_credentials' =>
          message,
        UnauthorizedException() => 'Your session has expired. Please sign in again.',
        ForbiddenException(:final message) => message,
        NotFoundException(:final message) => message,
        ValidationException(:final message) => message,
        ServerException() => 'Something went wrong on our side. Please try again.',
        ApiException(:final message) => message,
        _ => 'Something went wrong. Please try again.',
      };

  /// Offline failures get a softer treatment: the retry button stays, but the
  /// screen keeps whatever data it already had.
  static bool isOffline(Object error) => error is NetworkException;
}
