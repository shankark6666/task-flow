import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_route_parser.dart';
import 'package:task_flow/config/router/app_router_delegate.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/presentation/app_status_cubit.dart';
import 'package:task_flow/flavors.dart';
import 'package:task_flow/modules/auth/presentation/bloc/session_bloc.dart';
import 'package:task_flow/modules/settings/presentation/bloc/app_settings_cubit.dart';
import 'package:task_flow/theme/app_theme.dart';

Future<void> mainCommon() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setupServiceLocator();
  runApp(const TaskFlowApp());
}

/// The three app-wide BLoCs are provided here, above the router, because every
/// screen needs them and none of them belongs to a screen: who is signed in,
/// whether the app is online, and the user's preferences.
class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: sl<SessionBloc>()),
        BlocProvider.value(value: sl<AppStatusCubit>()),
        BlocProvider.value(value: sl<AppSettingsCubit>()),
      ],
      child: const _ActivityTracker(child: _TaskFlowMaterialApp()),
    );
  }
}

class _TaskFlowMaterialApp extends StatefulWidget {
  const _TaskFlowMaterialApp();

  @override
  State<_TaskFlowMaterialApp> createState() => _TaskFlowMaterialAppState();
}

class _TaskFlowMaterialAppState extends State<_TaskFlowMaterialApp> {
  // The delegate holds a Navigator key and listens to AppState, so it is built
  // once and kept — rebuilding it on every theme change would drop the stack.
  late final AppRouterDelegate _routerDelegate =
      AppRouterDelegate(appState: sl<AppState>());
  final _routeParser = AppRouteParser();

  @override
  void dispose() {
    _routerDelegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppSettingsCubit, AppSettingsState>(
      buildWhen: (previous, current) => previous.themeMode != current.themeMode,
      builder: (context, settings) => MaterialApp.router(
        title: Flavor.current.title,
        debugShowCheckedModeBanner: !Flavor.current.isProd,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.themeMode,
        routerDelegate: _routerDelegate,
        routeInformationParser: _routeParser,
      ),
    );
  }
}

/// Watches for interaction and resumption so [SessionBloc] can end a session
/// that has been idle too long. A shared laptop or a borrowed phone should not
/// stay signed in indefinitely just because nobody pressed "sign out".
class _ActivityTracker extends StatefulWidget {
  final Widget child;

  const _ActivityTracker({required this.child});

  @override
  State<_ActivityTracker> createState() => _ActivityTrackerState();
}

class _ActivityTrackerState extends State<_ActivityTracker>
    with WidgetsBindingObserver {
  DateTime _lastRecorded = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<SessionBloc>().add(const SessionResumed());
    }
  }

  /// Throttled: a scroll gesture must not write to disk on every frame.
  void _recordActivity() {
    final now = DateTime.now();
    if (now.difference(_lastRecorded) < const Duration(minutes: 1)) return;
    _lastRecorded = now;
    context.read<SessionBloc>().add(const SessionActivityRecorded());
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _recordActivity(),
        child: widget.child,
      );
}
