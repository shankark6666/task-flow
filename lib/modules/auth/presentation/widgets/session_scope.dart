import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';

/// Gives an authenticated page its session, and refuses to build without one.
///
/// The router already blocks unauthenticated deep links, and the backend
/// refuses tokenless requests — this is the third layer, and the one that keeps
/// every page from writing `session!`. If the session disappears underneath a
/// screen (a refresh that failed, an inactivity timeout), the user is returned
/// to Login instead of watching a page fail to render.
class SessionScope extends StatelessWidget {
  final Widget Function(BuildContext context, AuthSession session) builder;

  const SessionScope({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SessionBloc, SessionState>(
      listenWhen: (previous, current) => current is SessionUnauthenticated,
      listener: (context, state) => sl<AppState>().goTo(AppLink.toLogin()),
      builder: (context, state) {
        final session = state.session;
        if (session == null) {
          return const Scaffold(body: CenteredLoader());
        }
        return builder(context, session);
      },
    );
  }
}
