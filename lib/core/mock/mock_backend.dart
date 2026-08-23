import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/mock/mock_data_store.dart';
import 'package:task_flow/core/mock/mock_token.dart';
import 'package:task_flow/core/network/api_request.dart';

/// The server that isn't there.
///
/// Everything a real TaskFlow backend would be responsible for lives here and
/// nowhere else: routing, token validation, org scoping, role enforcement and
/// field validation. The app cannot reach the data except through this class,
/// which is what makes the authorization rules real rather than cosmetic — a
/// member who deep-links into an admin action is refused here, with the button
/// hidden or not.
class MockBackend {
  /// Matches the fixture's `access_token_expires_in_seconds`.
  static const accessTokenTtl = Duration(seconds: 900);
  static const refreshTokenTtl = Duration(seconds: 604800);

  /// Any id containing this fragment is treated as missing, so a reviewer (or a
  /// test) can produce a genuine 404 on demand. Documented in the README.
  static const notFoundTrigger = 'sim404';

  /// A project or task whose name/title starts with this is rejected by
  /// server-side validation — the quickest way to see a 422 rendered on a form.
  static const validationTrigger = '!';

  static const roleOrgAdmin = 'org_admin';
  static const roleMember = 'member';

  final MockDataStore _store;

  MockBackend(this._store);

  Future<ApiResponse> handle(ApiRequest request) async {
    final segments = Uri.parse(request.path).pathSegments;
    if (segments.isEmpty) {
      throw NotFoundException('No route for ${request.path}');
    }

    return switch (segments.first) {
      'auth' => _auth(request, segments),
      'organizations' => _organizations(request, segments),
      'projects' => _projects(request, segments),
      'tasks' => _tasks(request, segments),
      'notifications' => _notifications(request, segments),
      _ => throw NotFoundException('No route for ${request.path}'),
    };
  }

  // ── Auth ────────────────────────────────────────────────────────────────────

  Future<ApiResponse> _auth(ApiRequest request, List<String> segments) async {
    final action = segments.length > 1 ? segments[1] : '';

    switch ((request.method, action)) {
      case (HttpMethod.post, 'login'):
        return _login(_body(request));
      case (HttpMethod.post, 'register'):
        return _register(_body(request));
      case (HttpMethod.post, 'refresh'):
        return _refresh(_body(request));
      case (HttpMethod.get, 'me'):
        final session = _requireSession(request);
        return ApiResponse(data: _identityPayload(session));
      case (HttpMethod.post, 'debug'):
        // POST /auth/debug/expire — hands back an already-expired access token
        // so the refresh flow can be demonstrated without waiting 15 minutes.
        final session = _requireSession(request);
        return ApiResponse(
          data: _tokenPayload(session, accessTtl: const Duration(seconds: -1)),
        );
      default:
        throw NotFoundException('No route for ${request.path}');
    }
  }

  ApiResponse _login(Map<String, dynamic> body) {
    final email = (body['email'] as String? ?? '').trim().toLowerCase();
    final password = body['password'] as String? ?? '';

    _validate({
      if (email.isEmpty) 'email': 'Email is required',
      if (password.isEmpty) 'password': 'Password is required',
    });

    final credential = _credentials().firstWhere(
      (c) =>
          (c['email'] as String).toLowerCase() == email &&
          c['password'] == password,
      orElse: () => const {},
    );

    if (credential.isEmpty) {
      throw const UnauthorizedException(
        'Incorrect email or password',
        code: 'invalid_credentials',
      );
    }

    final user = _userByEmail(email);
    if (user == null) {
      throw const UnauthorizedException(
        'No account matches those credentials',
        code: 'invalid_credentials',
      );
    }

    final session = _MockSession(
      userId: user['id'] as String,
      orgId: credential['org_id'] as String,
      role: credential['role'] as String,
    );
    return ApiResponse(data: {
      ..._tokenPayload(session),
      ..._identityPayload(session),
    });
  }

  ApiResponse _register(Map<String, dynamic> body) {
    final name = (body['name'] as String? ?? '').trim();
    final email = (body['email'] as String? ?? '').trim().toLowerCase();
    final password = body['password'] as String? ?? '';

    _validate({
      if (name.length < 2) 'name': 'Enter your full name',
      if (!_looksLikeEmail(email)) 'email': 'Enter a valid email address',
      if (password.length < 8)
        'password': 'Password must be at least 8 characters',
      if (_userByEmail(email) != null)
        'email': 'An account with that email already exists',
    });

    // New accounts join the first organization as a plain member. A real
    // service would send an invite or create an org; the fixture has no notion
    // of either, and inventing one would not exercise anything the assignment
    // is asking about.
    final org = _store.collection(MockDataStore.organizations).first;
    final user = <String, dynamic>{
      'id': _store.nextId('user', MockDataStore.users),
      'name': name,
      'email': email,
      'avatar_url': null,
    };
    _store.collection(MockDataStore.users).add(user);
    _store.collection(MockDataStore.orgMembers).add({
      'org_id': org['id'],
      'user_id': user['id'],
      'role': roleMember,
    });
    // The password is validated and discarded — it is never stored, here or
    // anywhere else in the app.
    _store.persist();

    final session = _MockSession(
      userId: user['id'] as String,
      orgId: org['id'] as String,
      role: roleMember,
    );
    return ApiResponse(
      statusCode: 201,
      data: {..._tokenPayload(session), ..._identityPayload(session)},
    );
  }

  ApiResponse _refresh(Map<String, dynamic> body) {
    final token = MockToken.tryParse(body['refresh_token'] as String?);
    if (token == null || !token.isRefresh) {
      throw const UnauthorizedException(
        'Invalid refresh token',
        code: 'invalid_token',
      );
    }
    if (token.isExpired) {
      throw const UnauthorizedException(
        'Your session has expired, please sign in again',
        code: 'refresh_token_expired',
      );
    }
    final session = _MockSession(
      userId: token.subject,
      orgId: token.orgId,
      role: token.role,
    );
    return ApiResponse(data: _tokenPayload(session));
  }

  Map<String, dynamic> _tokenPayload(
    _MockSession session, {
    Duration accessTtl = accessTokenTtl,
  }) =>
      {
        'access_token': MockToken.issue(
          subject: session.userId,
          orgId: session.orgId,
          role: session.role,
          ttl: accessTtl,
        ),
        'refresh_token': MockToken.issue(
          subject: session.userId,
          orgId: session.orgId,
          role: session.role,
          ttl: refreshTokenTtl,
          isRefresh: true,
        ),
        'access_token_expires_in_seconds': accessTtl.inSeconds,
        'refresh_token_expires_in_seconds': refreshTokenTtl.inSeconds,
      };

  Map<String, dynamic> _identityPayload(_MockSession session) {
    final user = _store.findById(MockDataStore.users, session.userId);
    if (user == null) {
      throw const UnauthorizedException(
        'This account no longer exists',
        code: 'invalid_token',
      );
    }
    final org = _store.findById(MockDataStore.organizations, session.orgId);
    return {
      'user': user,
      'organization': org,
      'role': session.role,
    };
  }

  // ── Organizations ───────────────────────────────────────────────────────────

  Future<ApiResponse> _organizations(
    ApiRequest request,
    List<String> segments,
  ) async {
    final session = _requireSession(request);

    if (segments.length == 3 &&
        segments[2] == 'members' &&
        request.method == HttpMethod.get) {
      _requireSameOrg(session, segments[1]);
      return ApiResponse(data: _membersOf(session.orgId));
    }
    throw NotFoundException('No route for ${request.path}');
  }

  List<Map<String, dynamic>> _membersOf(String orgId) {
    final members = <Map<String, dynamic>>[];
    for (final membership in _store.collection(MockDataStore.orgMembers)) {
      if (membership['org_id'] != orgId) continue;
      final user =
          _store.findById(MockDataStore.users, membership['user_id'] as String);
      if (user == null) continue;
      members.add({
        'org_id': orgId,
        'role': membership['role'],
        'user': user,
      });
    }
    return members;
  }

  // ── Projects ────────────────────────────────────────────────────────────────

  Future<ApiResponse> _projects(
    ApiRequest request,
    List<String> segments,
  ) async {
    final session = _requireSession(request);

    // /projects
    if (segments.length == 1) {
      return switch (request.method) {
        HttpMethod.get => ApiResponse(data: _listProjects(session, request)),
        HttpMethod.post => _createProject(session, _body(request)),
        _ => throw NotFoundException('No route for ${request.path}'),
      };
    }

    final projectId = segments[1];

    // /projects/{id}/tasks
    if (segments.length == 3 && segments[2] == 'tasks') {
      final project = _requireProject(session, projectId);
      return ApiResponse(
        data: _tasksOfProject(project['id'] as String),
      );
    }

    // /projects/{id}
    return switch (request.method) {
      HttpMethod.get =>
        ApiResponse(data: _withTaskCount(_requireProject(session, projectId))),
      HttpMethod.patch =>
        _updateProject(session, projectId, _body(request)),
      HttpMethod.delete => _deleteProject(session, projectId),
      _ => throw NotFoundException('No route for ${request.path}'),
    };
  }

  List<Map<String, dynamic>> _listProjects(
    _MockSession session,
    ApiRequest request,
  ) {
    final requestedOrg = request.query['org_id'];
    if (requestedOrg != null) _requireSameOrg(session, requestedOrg);

    return _store
        .collection(MockDataStore.projects)
        .where((p) => p['org_id'] == session.orgId)
        .map(_withTaskCount)
        .toList();
  }

  ApiResponse _createProject(_MockSession session, Map<String, dynamic> body) {
    final name = (body['name'] as String? ?? '').trim();
    final description = (body['description'] as String? ?? '').trim();

    _validate({
      if (name.length < 3) 'name': 'Project name must be at least 3 characters',
      if (name.startsWith(validationTrigger))
        'name': 'That project name was rejected by the server',
      if (description.isEmpty) 'description': 'Add a short description',
    });

    final project = <String, dynamic>{
      'id': _store.nextId('proj', MockDataStore.projects),
      'org_id': session.orgId,
      'name': name,
      'description': description,
      'task_count': 0,
      'status': 'active',
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    _store.collection(MockDataStore.projects).add(project);
    _store.persist();
    return ApiResponse(statusCode: 201, data: _withTaskCount(project));
  }

  ApiResponse _updateProject(
    _MockSession session,
    String projectId,
    Map<String, dynamic> body,
  ) {
    final project = _requireProject(session, projectId);

    final name = (body['name'] as String? ?? project['name'] as String).trim();
    final description =
        (body['description'] as String? ?? project['description'] as String)
            .trim();

    _validate({
      if (name.length < 3) 'name': 'Project name must be at least 3 characters',
      if (name.startsWith(validationTrigger))
        'name': 'That project name was rejected by the server',
      if (description.isEmpty) 'description': 'Add a short description',
    });

    project
      ..['name'] = name
      ..['description'] = description;
    if (body['status'] != null) project['status'] = body['status'];
    _store.persist();
    return ApiResponse(data: _withTaskCount(project));
  }

  ApiResponse _deleteProject(_MockSession session, String projectId) {
    final project = _requireProject(session, projectId);
    // The rule the UI also expresses by hiding the button — enforced here so
    // hiding it is a courtesy, not the control.
    _requireAdmin(session, 'Only an organization admin can delete a project');

    _store.collection(MockDataStore.projects).remove(project);
    _store
        .collection(MockDataStore.tasks)
        .removeWhere((t) => t['project_id'] == projectId);
    _store.persist();
    return const ApiResponse(statusCode: 204);
  }

  Map<String, dynamic> _requireProject(_MockSession session, String projectId) {
    final project = _store.findById(MockDataStore.projects, projectId);
    if (project == null || projectId.contains(notFoundTrigger)) {
      throw NotFoundException('Project $projectId could not be found');
    }
    _requireSameOrg(session, project['org_id'] as String);
    return project;
  }

  Map<String, dynamic> _withTaskCount(Map<String, dynamic> project) => {
        ...project,
        'task_count': _store
            .collection(MockDataStore.tasks)
            .where((t) => t['project_id'] == project['id'])
            .length,
      };

  // ── Tasks ───────────────────────────────────────────────────────────────────

  Future<ApiResponse> _tasks(ApiRequest request, List<String> segments) async {
    final session = _requireSession(request);

    if (segments.length == 1) {
      return switch (request.method) {
        HttpMethod.get => ApiResponse(data: _listTasks(session, request)),
        HttpMethod.post => _createTask(session, _body(request)),
        _ => throw NotFoundException('No route for ${request.path}'),
      };
    }

    final taskId = segments[1];

    if (segments.length == 3) {
      return switch ((request.method, segments[2])) {
        (HttpMethod.patch, 'assignee') =>
          _assignTask(session, taskId, _body(request)),
        (HttpMethod.get, 'comments') =>
          ApiResponse(data: _commentsOf(_requireTask(session, taskId))),
        _ => throw NotFoundException('No route for ${request.path}'),
      };
    }

    return switch (request.method) {
      HttpMethod.get => ApiResponse(data: _requireTask(session, taskId)),
      HttpMethod.patch => _updateTask(session, taskId, _body(request)),
      HttpMethod.delete => _deleteTask(session, taskId),
      _ => throw NotFoundException('No route for ${request.path}'),
    };
  }

  List<Map<String, dynamic>> _listTasks(
    _MockSession session,
    ApiRequest request,
  ) {
    final projectIds = _projectIdsOf(session.orgId);
    var tasks = _store
        .collection(MockDataStore.tasks)
        .where((t) => projectIds.contains(t['project_id']));

    final projectId = request.query['project_id'];
    if (projectId != null && projectId.isNotEmpty) {
      _requireProject(session, projectId);
      tasks = tasks.where((t) => t['project_id'] == projectId);
    }
    final status = request.query['status'];
    if (status != null && status.isNotEmpty) {
      tasks = tasks.where((t) => t['status'] == status);
    }
    final assigneeId = request.query['assignee_id'];
    if (assigneeId != null && assigneeId.isNotEmpty) {
      tasks = tasks.where((t) => t['assignee_id'] == assigneeId);
    }
    return tasks.toList();
  }

  List<Map<String, dynamic>> _tasksOfProject(String projectId) => _store
      .collection(MockDataStore.tasks)
      .where((t) => t['project_id'] == projectId)
      .toList();

  ApiResponse _createTask(_MockSession session, Map<String, dynamic> body) {
    final projectId = body['project_id'] as String? ?? '';
    _requireProject(session, projectId);

    final title = (body['title'] as String? ?? '').trim();
    final assigneeId = body['assignee_id'] as String?;

    _validate({
      if (title.length < 3) 'title': 'Task title must be at least 3 characters',
      if (title.startsWith(validationTrigger))
        'title': 'That task title was rejected by the server',
      ..._assigneeErrors(session, assigneeId),
    });

    final task = <String, dynamic>{
      'id': _store.nextId('task', MockDataStore.tasks),
      'project_id': projectId,
      'title': title,
      'description': (body['description'] as String? ?? '').trim(),
      'status': body['status'] ?? 'todo',
      'priority': body['priority'] ?? 'medium',
      'assignee_id': assigneeId,
      'due_date': body['due_date'],
      'created_at': DateTime.now().toUtc().toIso8601String(),
    };
    _store.collection(MockDataStore.tasks).add(task);
    _notifyAssignment(task, assigneeId);
    _store.persist();
    return ApiResponse(statusCode: 201, data: task);
  }

  ApiResponse _updateTask(
    _MockSession session,
    String taskId,
    Map<String, dynamic> body,
  ) {
    final task = _requireTask(session, taskId);

    final title = (body['title'] as String? ?? task['title'] as String).trim();
    final hasAssigneeKey = body.containsKey('assignee_id');
    final assigneeId =
        hasAssigneeKey ? body['assignee_id'] as String? : task['assignee_id'] as String?;

    _validate({
      if (title.length < 3) 'title': 'Task title must be at least 3 characters',
      if (title.startsWith(validationTrigger))
        'title': 'That task title was rejected by the server',
      ..._assigneeErrors(session, assigneeId),
    });

    task['title'] = title;
    for (final field in ['description', 'status', 'priority', 'due_date']) {
      if (body.containsKey(field)) task[field] = body[field];
    }
    if (hasAssigneeKey && task['assignee_id'] != assigneeId) {
      task['assignee_id'] = assigneeId;
      _notifyAssignment(task, assigneeId);
    }
    _store.persist();
    return ApiResponse(data: task);
  }

  ApiResponse _assignTask(
    _MockSession session,
    String taskId,
    Map<String, dynamic> body,
  ) {
    final task = _requireTask(session, taskId);
    final assigneeId = body['assignee_id'] as String?;

    // The picker only lists this org's members, but the rule lives here, so
    // assigning someone from another org fails even if the list is bypassed.
    _validate(_assigneeErrors(session, assigneeId));

    task['assignee_id'] = assigneeId;
    _notifyAssignment(task, assigneeId);
    _store.persist();
    return ApiResponse(data: task);
  }

  ApiResponse _deleteTask(_MockSession session, String taskId) {
    final task = _requireTask(session, taskId);
    _store.collection(MockDataStore.tasks).remove(task);
    _store
        .collection(MockDataStore.comments)
        .removeWhere((c) => c['task_id'] == taskId);
    _store.persist();
    return const ApiResponse(statusCode: 204);
  }

  Map<String, String> _assigneeErrors(
    _MockSession session,
    String? assigneeId,
  ) {
    if (assigneeId == null || assigneeId.isEmpty) return const {};
    final isMember = _store.collection(MockDataStore.orgMembers).any(
          (m) => m['org_id'] == session.orgId && m['user_id'] == assigneeId,
        );
    return isMember
        ? const {}
        : {'assignee_id': 'That user is not a member of this organization'};
  }

  Map<String, dynamic> _requireTask(_MockSession session, String taskId) {
    final task = _store.findById(MockDataStore.tasks, taskId);
    if (task == null || taskId.contains(notFoundTrigger)) {
      throw NotFoundException('Task $taskId could not be found');
    }
    final project =
        _store.findById(MockDataStore.projects, task['project_id'] as String);
    _requireSameOrg(session, project?['org_id'] as String? ?? '');
    return task;
  }

  List<Map<String, dynamic>> _commentsOf(Map<String, dynamic> task) => _store
      .collection(MockDataStore.comments)
      .where((c) => c['task_id'] == task['id'])
      .toList();

  void _notifyAssignment(Map<String, dynamic> task, String? assigneeId) {
    if (assigneeId == null || assigneeId.isEmpty) return;
    _store.collection(MockDataStore.notifications).add({
      'id': _store.nextId('notif', MockDataStore.notifications),
      'user_id': assigneeId,
      'type': 'task_assigned',
      'task_id': task['id'],
      'message': 'You were assigned to "${task['title']}"',
      'read': false,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  // ── Notifications ───────────────────────────────────────────────────────────

  Future<ApiResponse> _notifications(
    ApiRequest request,
    List<String> segments,
  ) async {
    final session = _requireSession(request);

    if (segments.length == 1 && request.method == HttpMethod.get) {
      final mine = _store
          .collection(MockDataStore.notifications)
          .where((n) => n['user_id'] == session.userId)
          .toList();
      return ApiResponse(data: mine);
    }

    if (segments.length == 3 &&
        segments[2] == 'read' &&
        request.method == HttpMethod.patch) {
      final notification =
          _store.findById(MockDataStore.notifications, segments[1]);
      if (notification == null || notification['user_id'] != session.userId) {
        throw NotFoundException('Notification ${segments[1]} could not be found');
      }
      notification['read'] = true;
      _store.persist();
      return ApiResponse(data: notification);
    }

    throw NotFoundException('No route for ${request.path}');
  }

  // ── Session, scoping and validation ─────────────────────────────────────────

  _MockSession _requireSession(ApiRequest request) {
    final header = request.headers['Authorization'];
    final raw = header != null && header.startsWith('Bearer ')
        ? header.substring(7)
        : null;

    final token = MockToken.tryParse(raw);
    if (token == null || token.isRefresh) {
      throw const UnauthorizedException(
        'Authentication required',
        code: 'invalid_token',
      );
    }
    if (token.isExpired) {
      // The interceptor watches for exactly this code and refreshes.
      throw const UnauthorizedException(
        'Access token has expired',
        code: 'token_expired',
      );
    }
    return _MockSession(
      userId: token.subject,
      orgId: token.orgId,
      role: token.role,
    );
  }

  void _requireSameOrg(_MockSession session, String orgId) {
    if (session.orgId != orgId) {
      throw const ForbiddenException(
        'This resource belongs to another organization',
      );
    }
  }

  void _requireAdmin(_MockSession session, String message) {
    if (session.role != roleOrgAdmin) throw ForbiddenException(message);
  }

  void _validate(Map<String, String> errors) {
    if (errors.isEmpty) return;
    throw ValidationException(errors.values.first, fieldErrors: errors);
  }

  // ── Fixture lookups ─────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _credentials() =>
      (_store.object(MockDataStore.authMock)['test_credentials'] as List)
          .cast<Map<String, dynamic>>();

  Map<String, dynamic>? _userByEmail(String email) {
    for (final user in _store.collection(MockDataStore.users)) {
      if ((user['email'] as String).toLowerCase() == email.toLowerCase()) {
        return user;
      }
    }
    return null;
  }

  Set<String> _projectIdsOf(String orgId) => _store
      .collection(MockDataStore.projects)
      .where((p) => p['org_id'] == orgId)
      .map((p) => p['id'] as String)
      .toSet();

  bool _looksLikeEmail(String value) =>
      RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(value);

  Map<String, dynamic> _body(ApiRequest request) =>
      (request.body as Map?)?.cast<String, dynamic>() ?? const {};
}

/// Who the bearer token says is calling.
class _MockSession {
  final String userId;
  final String orgId;
  final String role;

  const _MockSession({
    required this.userId,
    required this.orgId,
    required this.role,
  });
}
