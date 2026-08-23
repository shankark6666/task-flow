// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RouterGenerator
// **************************************************************************

// ignore_for_file: prefer_const_constructors
class AppLink {
  // ── Path constants ──────────────────────────────────────────────────────────
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String projects = '/projects';
  static const String tasks = '/tasks';
  static const String notifications = '/notifications';
  static const String settings = '/settings';
  static const String projectDetail = '/project-detail';
  static const String projectForm = '/project-form';
  static const String taskDetail = '/task-detail';
  static const String taskForm = '/task-form';

  static final List<String> allPaths = [
    splash,
    login,
    register,
    dashboard,
    projects,
    tasks,
    notifications,
    settings,
    projectDetail,
    projectForm,
    taskDetail,
    taskForm,
  ];

  // ── Core fields ─────────────────────────────────────────────────────────────
  final String location;
  final Map<String, String>? options;
  final RouteAction routeAction;

  const AppLink({
    required this.location,
    this.options,
    this.routeAction = RouteAction.push,
  });

  // ── Type-safe navigation factories ──────────────────────────────────────────
  static AppLink toSplash() =>
      const AppLink(location: splash, routeAction: RouteAction.replace);

  static AppLink toLogin() =>
      const AppLink(location: login, routeAction: RouteAction.replace);

  static AppLink toRegister() => const AppLink(location: register);

  static AppLink toDashboard() =>
      const AppLink(location: dashboard, routeAction: RouteAction.replace);

  static AppLink toProjects() =>
      const AppLink(location: projects, routeAction: RouteAction.replace);

  static AppLink toTasks({required String projectId}) => AppLink(
    location: tasks,
    options: {'projectId': projectId},
    routeAction: RouteAction.replace,
  );

  static AppLink toNotifications() =>
      const AppLink(location: notifications, routeAction: RouteAction.replace);

  static AppLink toSettings() =>
      const AppLink(location: settings, routeAction: RouteAction.replace);

  static AppLink toProjectDetail({required String projectId}) =>
      AppLink(location: projectDetail, options: {'projectId': projectId});

  static AppLink toProjectForm({required String projectId}) =>
      AppLink(location: projectForm, options: {'projectId': projectId});

  static AppLink toTaskDetail({required String taskId}) =>
      AppLink(location: taskDetail, options: {'taskId': taskId});

  static AppLink toTaskForm({
    required String projectId,
    required String taskId,
  }) => AppLink(
    location: taskForm,
    options: {'projectId': projectId, 'taskId': taskId},
  );

  // ── Screen factory ──────────────────────────────────────────────────────────
  static Widget getScreen(AppLink link) => switch (link.location) {
    login => const LoginPage(),
    register => const RegisterPage(),
    dashboard => const DashboardPage(),
    projects => const ProjectsPage(),
    tasks => TasksPage(projectId: link.options?['projectId'] ?? ''),
    notifications => const NotificationsPage(),
    settings => const SettingsPage(),
    projectDetail => ProjectDetailPage(
      projectId: link.options?['projectId'] ?? '',
    ),
    projectForm => ProjectFormPage(projectId: link.options?['projectId'] ?? ''),
    taskDetail => TaskDetailPage(taskId: link.options?['taskId'] ?? ''),
    taskForm => TaskFormPage(
      projectId: link.options?['projectId'] ?? '',
      taskId: link.options?['taskId'] ?? '',
    ),
    _ => const SplashPage(),
  };

  // ── Deep-link support ───────────────────────────────────────────────────────
  static AppLink fromLocation(String? location) {
    final uri = Uri.parse(Uri.decodeFull(location ?? ''));
    final Map<String, String>? opts = uri.queryParameters.isNotEmpty
        ? uri.queryParameters
        : null;
    final path = allPaths.firstWhere(
      (p) => p.toLowerCase() == uri.path.toLowerCase(),
      orElse: () => splash,
    );
    final action = switch (path) {
      splash => RouteAction.replace,
      login => RouteAction.replace,
      dashboard => RouteAction.replace,
      projects => RouteAction.replace,
      tasks => RouteAction.replace,
      notifications => RouteAction.replace,
      settings => RouteAction.replace,
      _ => RouteAction.push,
    };
    return AppLink(location: path, options: opts, routeAction: action);
  }

  String toLocation() =>
      Uri(path: location, queryParameters: options).toString();

  bool get isAuthRoute =>
      location == splash || location == login || location == register;

  String get pageTitle => switch (location) {
    splash => 'Splash',
    login => 'Login',
    register => 'Register',
    dashboard => 'Dashboard',
    projects => 'Projects',
    tasks => 'Tasks',
    notifications => 'Notifications',
    settings => 'Settings',
    projectDetail => 'Project Detail',
    projectForm => 'Project Form',
    taskDetail => 'Task Detail',
    taskForm => 'Task Form',
    _ => Flavor.current.title,
  };

  @override
  String toString() =>
      'AppLink(location: $location, options: $options, action: $routeAction)';
}
