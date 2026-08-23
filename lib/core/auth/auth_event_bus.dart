import 'dart:async';

/// Lets the data layer tell the app that the session is gone without holding a
/// reference to navigation. The interceptor fires it when a refresh fails; the
/// router listens and drops the user back on Login.
class AuthEventBus {
  final _sessionExpired = StreamController<void>.broadcast();

  Stream<void> get onSessionExpired => _sessionExpired.stream;

  void notifySessionExpired() => _sessionExpired.add(null);

  void dispose() => _sessionExpired.close();
}
