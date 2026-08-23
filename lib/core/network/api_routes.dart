/// Every endpoint the app talks to, in one place.
///
/// The mock backend answers these paths; a real service would too. Keeping the
/// strings here means swapping transports never turns into a string hunt.
class ApiRoutes {
  const ApiRoutes._();

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const refresh = '/auth/refresh';
  static const me = '/auth/me';

  // ── Organizations ─────────────────────────────────────────────────────────
  static String orgMembers(String orgId) => '/organizations/$orgId/members';

  // ── Projects ──────────────────────────────────────────────────────────────
  static const projects = '/projects';
  static String project(String id) => '/projects/$id';
  static String projectTasks(String id) => '/projects/$id/tasks';

  // ── Tasks ─────────────────────────────────────────────────────────────────
  static const tasks = '/tasks';
  static String task(String id) => '/tasks/$id';
  static String taskAssignee(String id) => '/tasks/$id/assignee';
  static String taskComments(String id) => '/tasks/$id/comments';

  // ── Notifications ─────────────────────────────────────────────────────────
  static const notifications = '/notifications';
  static String notificationRead(String id) => '/notifications/$id/read';
}
