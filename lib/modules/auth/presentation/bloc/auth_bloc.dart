import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/domain/usecases/auth_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const [];
}

class LoginSubmitted extends AuthEvent {
  final String email;
  final String password;

  const LoginSubmitted({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

class RegisterSubmitted extends AuthEvent {
  final String name;
  final String email;
  final String password;

  const RegisterSubmitted({
    required this.name,
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [name, email, password];
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthInProgress extends AuthState {
  const AuthInProgress();
}

class AuthSucceeded extends AuthState {
  final AuthSession session;

  const AuthSucceeded(this.session);

  @override
  List<Object?> get props => [session];
}

class AuthFailed extends AuthState {
  final String message;

  /// Server-side field rejections, keyed by field name, so a form can show them
  /// under the input that caused them instead of in a generic banner.
  final Map<String, String> fieldErrors;

  const AuthFailed(this.message, {this.fieldErrors = const {}});

  @override
  List<Object?> get props => [message, fieldErrors];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

/// Drives the Login and Register forms. Deliberately short-lived: one per form,
/// created by the page, so a failed attempt never leaks into the next screen.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase _login;
  final RegisterUseCase _register;

  AuthBloc(this._login, this._register) : super(const AuthInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
    on<RegisterSubmitted>(_onRegisterSubmitted);
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthInProgress());
    try {
      emit(AuthSucceeded(
        await _login(email: event.email, password: event.password),
      ));
    } catch (error) {
      emit(_failure(error));
    }
  }

  Future<void> _onRegisterSubmitted(
    RegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthInProgress());
    try {
      emit(AuthSucceeded(await _register(
        name: event.name,
        email: event.email,
        password: event.password,
      )));
    } catch (error) {
      emit(_failure(error));
    }
  }

  AuthFailed _failure(Object error) {
    final api = toApiException(error);
    return AuthFailed(
      ErrorPresenter.message(api),
      fieldErrors: api is ValidationException ? api.fieldErrors : const {},
    );
  }
}
