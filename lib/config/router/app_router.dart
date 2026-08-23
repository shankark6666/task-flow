// ignore_for_file: unused_import
import 'package:flutter/material.dart';
import 'package:task_flow/config/router/route_action.dart';
import 'package:task_flow/config/router/router_annotations.dart';
import 'package:task_flow/flavors.dart';
import 'package:task_flow/modules/auth/presentation/pages/login_page.dart';
import 'package:task_flow/modules/auth/presentation/pages/register_page.dart';
import 'package:task_flow/modules/auth/presentation/pages/splash_page.dart';
import 'package:task_flow/modules/dashboard/presentation/pages/dashboard_page.dart';
import 'package:task_flow/modules/notifications/presentation/pages/notifications_page.dart';
import 'package:task_flow/modules/projects/presentation/pages/project_detail_page.dart';
import 'package:task_flow/modules/projects/presentation/pages/project_form_page.dart';
import 'package:task_flow/modules/projects/presentation/pages/projects_page.dart';
import 'package:task_flow/modules/settings/presentation/pages/settings_page.dart';
import 'package:task_flow/modules/tasks/presentation/pages/task_detail_page.dart';
import 'package:task_flow/modules/tasks/presentation/pages/task_form_page.dart';
import 'package:task_flow/modules/tasks/presentation/pages/tasks_page.dart';

part 'app_router.g.dart';

// ─────────────────────────────────────────────────────────────────────────────
// To add a screen:
//   1. Import the page widget above.
//   2. Add a TaskFlowRoute(...) entry below.
//   3. Run: dart run build_runner build
// AppLink — paths, navigation factories, the screen switch and deep-link
// parsing — is regenerated from this list. Nothing else needs editing.
// ─────────────────────────────────────────────────────────────────────────────

@TaskFlowRouter(
  routes: [
    // ── Reachable without a session ─────────────────────────────────────────
    // Splash is first, so it is also the fallback for an unknown deep link:
    // it re-checks the session and routes properly instead of guessing.
    TaskFlowRoute(page: SplashPage, isAuthRoute: true),
    TaskFlowRoute(page: LoginPage, isAuthRoute: true),
    TaskFlowRoute(page: RegisterPage, isAuthRoute: true, action: RouteAction.push),

    // ── Top-level destinations (reset the stack) ────────────────────────────
    TaskFlowRoute(page: DashboardPage),
    TaskFlowRoute(page: ProjectsPage),

    // params inferred from TasksPage({required String projectId})
    // — empty projectId means "every task in the organization"
    TaskFlowRoute(page: TasksPage),
    TaskFlowRoute(page: NotificationsPage),
    TaskFlowRoute(page: SettingsPage),

    // ── Pushed screens ──────────────────────────────────────────────────────
    TaskFlowRoute(page: ProjectDetailPage, action: RouteAction.push),

    // empty projectId means "create"
    TaskFlowRoute(page: ProjectFormPage, action: RouteAction.push),
    TaskFlowRoute(page: TaskDetailPage, action: RouteAction.push),

    // empty taskId means "create"
    TaskFlowRoute(page: TaskFormPage, action: RouteAction.push),
  ],
)
class AppRouter {}
