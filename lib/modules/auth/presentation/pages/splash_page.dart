import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The session check.
///
/// Nothing is decided here: the page asks [SessionBloc] to restore whatever is
/// in secure storage and routes on the answer. That keeps "is this session
/// still good?" — token expiry, inactivity timeout — in one testable place
/// rather than in a widget's initState.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    context.read<SessionBloc>().add(const SessionStarted());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocListener<SessionBloc, SessionState>(
      listener: (context, state) {
        switch (state) {
          case SessionAuthenticated():
            sl<AppState>().goTo(AppLink.toDashboard());
          case SessionUnauthenticated(:final wasExpired):
            sl<AppState>().goTo(AppLink.toLogin());
            if (wasExpired) {
              showAppSnackBar(
                context,
                'Your session expired. Please sign in again.',
              );
            }
          case SessionInitial():
          case SessionChecking():
            break;
        }
      },
      child: Scaffold(
        backgroundColor: theme.colorScheme.primary,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(Radii.lg),
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 38,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: Spacing.lg),
              Text(
                'TaskFlow',
                style: theme.textTheme.headlineMedium
                    ?.copyWith(color: theme.colorScheme.onPrimary),
              ),
              const SizedBox(height: Spacing.sm),
              Text(
                'Projects, tasks, and who is doing what',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onPrimary.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: Spacing.xl),
              SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
