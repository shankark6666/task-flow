import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/auth/auth_event_bus.dart';
import 'package:task_flow/core/services/preferences_service.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/domain/usecases/auth_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class SessionEvent extends Equatable {
  const SessionEvent();

  @override
  List<Object?> get props => const [];
}

/// Fired by the splash screen: restore a session if there is one.
class SessionStarted extends SessionEvent {
  const SessionStarted();
}

/// Fired after a successful login or registration.
class SessionSignedIn extends SessionEvent {
  final AuthSession session;

  const SessionSignedIn(this.session);

  @override
  List<Object?> get props => [session];
}

class SessionSignOutRequested extends SessionEvent {
  const SessionSignOutRequested();
}

/// The data layer could not refresh — the session is over, and the user should
/// be told why rather than silently bounced.
class SessionExpired extends SessionEvent {
  const SessionExpired();
}

/// Any interaction. Resets the inactivity clock.
class SessionActivityRecorded extends SessionEvent {
  const SessionActivityRecorded();
}

/// The app came back to the foreground; check whether it was away too long.
class SessionResumed extends SessionEvent {
  const SessionResumed();
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class SessionState extends Equatable {
  const SessionState();

  AuthSession? get session => null;

  @override
  List<Object?> get props => const [];
}

class SessionInitial extends SessionState {
  const SessionInitial();
}

class SessionChecking extends SessionState {
  const SessionChecking();
}

class SessionAuthenticated extends SessionState {
  @override
  final AuthSession session;

  const SessionAuthenticated(this.session);

  @override
  List<Object?> get props => [session];
}

class SessionUnauthenticated extends SessionState {
  /// True when the user was signed in and got kicked out — worth a message.
  final bool wasExpired;

  const SessionUnauthenticated({this.wasExpired = false});

  @override
  List<Object?> get props => [wasExpired];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

/// The app-wide answer to "who is signed in?".
///
/// Every other BLoC that needs an org id or a role reads it from here rather
/// than from storage, so there is one source of truth and one place that
/// decides when a session ends.
class SessionBloc extends Bloc<SessionEvent, SessionState> {
  /// How long the app may sit untouched in the background before the session is
  /// dropped. Short enough to matter on a shared device, long enough not to
  /// annoy someone who took a phone call.
  static const inactivityTimeout = Duration(minutes: 30);

  final RestoreSessionUseCase _restoreSession;
  final LogoutUseCase _logout;
  final AuthEventBus _eventBus;
  final PreferencesService _preferences;

  late final StreamSubscription<void> _expirySubscription;

  SessionBloc(
    this._restoreSession,
    this._logout,
    this._eventBus,
    this._preferences,
  ) : super(const SessionInitial()) {
    on<SessionStarted>(_onStarted);
    on<SessionSignedIn>(_onSignedIn);
    on<SessionSignOutRequested>(_onSignOutRequested);
    on<SessionExpired>(_onExpired);
    on<SessionActivityRecorded>(_onActivityRecorded);
    on<SessionResumed>(_onResumed);

    _expirySubscription =
        _eventBus.onSessionExpired.listen((_) => add(const SessionExpired()));
  }

  Future<void> _onStarted(
    SessionStarted event,
    Emitter<SessionState> emit,
  ) async {
    emit(const SessionChecking());
    if (_hasTimedOut) {
      await _logout();
      await _clearActivity();
      emit(const SessionUnauthenticated(wasExpired: true));
      return;
    }
    final session = await _restoreSession();
    if (session == null) {
      emit(const SessionUnauthenticated());
      return;
    }
    await _touchActivity();
    emit(SessionAuthenticated(session));
  }

  Future<void> _onSignedIn(
    SessionSignedIn event,
    Emitter<SessionState> emit,
  ) async {
    await _touchActivity();
    emit(SessionAuthenticated(event.session));
  }

  Future<void> _onSignOutRequested(
    SessionSignOutRequested event,
    Emitter<SessionState> emit,
  ) async {
    await _logout();
    await _clearActivity();
    emit(const SessionUnauthenticated());
  }

  Future<void> _onExpired(
    SessionExpired event,
    Emitter<SessionState> emit,
  ) async {
    if (state is! SessionAuthenticated) return;
    await _logout();
    await _clearActivity();
    emit(const SessionUnauthenticated(wasExpired: true));
  }

  Future<void> _onActivityRecorded(
    SessionActivityRecorded event,
    Emitter<SessionState> emit,
  ) async {
    if (state is SessionAuthenticated) await _touchActivity();
  }

  Future<void> _onResumed(
    SessionResumed event,
    Emitter<SessionState> emit,
  ) async {
    if (state is! SessionAuthenticated) return;
    if (!_hasTimedOut) {
      await _touchActivity();
      return;
    }
    await _logout();
    await _clearActivity();
    emit(const SessionUnauthenticated(wasExpired: true));
  }

  bool get _hasTimedOut {
    final last = _preferences.get<int>(PreferencesService.lastActivityAt);
    if (last == null) return false;
    final elapsed = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(last),
    );
    return elapsed > inactivityTimeout;
  }

  Future<void> _touchActivity() => _preferences.set<int>(
        PreferencesService.lastActivityAt,
        DateTime.now().millisecondsSinceEpoch,
      );

  Future<void> _clearActivity() =>
      _preferences.remove(PreferencesService.lastActivityAt);

  @override
  Future<void> close() {
    _expirySubscription.cancel();
    return super.close();
  }
}
