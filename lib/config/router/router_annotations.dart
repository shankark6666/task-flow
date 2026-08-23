import 'package:task_flow/config/router/route_action.dart';

/// A typed parameter carried to a screen through the link's options map.
///
/// [name] must match the page constructor's named parameter. Supported types
/// are [String] (default), [int], [double] and [bool] — anything richer belongs
/// in a repository lookup keyed by an id, not in the URL.
class RouteParam {
  final String name;
  final Type type;

  const RouteParam(this.name, {this.type = String});
}

/// Declares one navigable screen.
///
/// Only [page] is required; everything else is inferred:
///
/// * [name]   — `ProjectDetailPage` → `projectDetail`
/// * [path]   — `projectDetail` → `/project-detail`
/// * [title]  — `ProjectDetailPage` → `Project Detail`
/// * [params] — read off the page's constructor when not declared
/// * [action] — defaults to [RouteAction.replace]
/// * [isAuthRoute] — true for screens reachable without a session
class TaskFlowRoute {
  final String? name;
  final String? path;
  final String? title;
  final Type page;
  final List<RouteParam> params;
  final RouteAction action;
  final bool isAuthRoute;

  const TaskFlowRoute({
    required this.page,
    this.name,
    this.path,
    this.title,
    this.params = const [],
    this.action = RouteAction.replace,
    this.isAuthRoute = false,
  });
}

/// Placed on a single class to declare every route in the app. The generator
/// emits a complete `AppLink` class: path constants, type-safe navigation
/// factories, the screen factory and deep-link parsing.
///
/// [routes] must list auth routes first. The first `isAuthRoute: true` route
/// with `action: replace` becomes the unauthenticated fallback.
class TaskFlowRouter {
  final List<TaskFlowRoute> routes;
  const TaskFlowRouter({required this.routes});
}
