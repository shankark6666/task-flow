import 'package:task_flow/core/cache/local_cache_service.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/core/offline/pending_operation.dart';
import 'package:task_flow/core/offline/pending_operations_queue.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/modules/tasks/data/models/comment_model.dart';
import 'package:task_flow/modules/tasks/data/models/task_model.dart';
import 'package:task_flow/modules/tasks/data/sources/remote/tasks_api.dart';
import 'package:task_flow/modules/tasks/domain/entities/comment_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/repositories/tasks_repository.dart';

/// Tasks are the one thing this app lets you change while offline.
///
/// A status or priority nudge is cheap to replay and painful to lose, so those
/// go into the pending queue and are applied optimistically on top of whatever
/// the app can read — cache or network — until the queue drains. Creating and
/// deleting are not queued: they need a server-assigned id and a confirmation
/// the user should not have to take on faith.
class TasksRepositoryImpl implements TasksRepository {
  final TasksRemoteDataSource _remote;
  final LocalCacheService _cache;
  final PendingOperationsQueue _pending;

  TasksRepositoryImpl(this._remote, this._cache, this._pending);

  @override
  Future<DataSnapshot<List<TaskEntity>>> getTasks({
    required String orgId,
    String projectId = '',
  }) async {
    final cacheKey = LocalCacheService.tasks(orgId, projectId);
    try {
      final tasks = await _remote.fetchTasks(projectId: projectId);
      await _cache.write(cacheKey, tasks.map((t) => t.toJson()).toList());
      return DataSnapshot.fresh(_withPending(tasks));
    } on NetworkException {
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      final rows = (entry.payload as List).cast<Map<String, dynamic>>();
      return DataSnapshot(
        data: _withPending(rows.map(TaskModel.fromJson).toList()),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }

  @override
  Future<DataSnapshot<TaskEntity>> getTask(String taskId) async {
    final cacheKey = LocalCacheService.task(taskId);
    try {
      final task = await _remote.fetchTask(taskId);
      await _cache.write(cacheKey, task.toJson());
      return DataSnapshot.fresh(_applyPending(task.toEntity()));
    } on NetworkException {
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      final task = TaskModel.fromJson(
        (entry.payload as Map).cast<String, dynamic>(),
      );
      return DataSnapshot(
        data: _applyPending(task.toEntity()),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }

  @override
  Future<TaskEntity> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskStatus status,
    required TaskPriority priority,
    String? assigneeId,
    DateTime? dueDate,
  }) async {
    final created = await _remote.createTask(
      CreateTaskRequest(
        projectId: projectId,
        title: title,
        description: description,
        status: status.wireValue,
        priority: priority.wireValue,
        assigneeId: assigneeId,
        dueDate: dueDate == null ? null : AppDateFormat.wire(dueDate),
      ),
    );
    return created.toEntity();
  }

  @override
  Future<TaskEntity> updateTask({
    required String taskId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) async {
    final request = UpdateTaskRequest(
      title: title,
      description: description,
      status: status?.wireValue,
      priority: priority?.wireValue,
      dueDate: dueDate == null ? null : AppDateFormat.wire(dueDate),
      clearDueDate: clearDueDate,
    );

    try {
      final updated = await _remote.updateTask(taskId, request);
      await _cache.write(LocalCacheService.task(taskId), updated.toJson());
      return updated.toEntity();
    } on NetworkException {
      // Only the cheap, replayable edits are queued. A full rewrite of the task
      // is not: the user is on the form and can be told to try again.
      final isQuickEdit = title == null && description == null;
      if (!isQuickEdit) rethrow;

      await _pending.enqueue(
        PendingOperation(
          id: 'op_${DateTime.now().microsecondsSinceEpoch}',
          taskId: taskId,
          method: HttpMethod.patch,
          path: ApiRoutes.task(taskId),
          body: request.toJson(),
          createdAt: DateTime.now(),
        ),
      );
      final cached = _cache.read(LocalCacheService.task(taskId));
      if (cached == null) rethrow;
      return _applyPending(
        TaskModel.fromJson((cached.payload as Map).cast<String, dynamic>())
            .toEntity(),
      );
    }
  }

  @override
  Future<TaskEntity> assignTask({
    required String taskId,
    required String? assigneeId,
  }) async {
    final updated = await _remote.assignTask(
      taskId,
      AssignTaskRequest(assigneeId),
    );
    await _cache.write(LocalCacheService.task(taskId), updated.toJson());
    return updated.toEntity();
  }

  @override
  Future<void> deleteTask(String taskId) async {
    await _remote.deleteTask(taskId);
    await _cache.remove(LocalCacheService.task(taskId));
  }

  @override
  Future<DataSnapshot<List<CommentEntity>>> getComments(String taskId) async {
    final cacheKey = LocalCacheService.comments(taskId);
    try {
      final comments = await _remote.fetchComments(taskId);
      await _cache.write(cacheKey, comments.map((c) => c.toJson()).toList());
      return DataSnapshot.fresh(comments.map((c) => c.toEntity()).toList());
    } on NetworkException {
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      final rows = (entry.payload as List).cast<Map<String, dynamic>>();
      return DataSnapshot(
        data: rows.map(CommentModel.fromJson).map((c) => c.toEntity()).toList(),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }

  List<TaskEntity> _withPending(List<TaskModel> tasks) =>
      tasks.map((t) => _applyPending(t.toEntity())).toList();

  /// Replays the queued edits for a task on top of the server's version, so a
  /// change made offline stays visible until it actually syncs.
  TaskEntity _applyPending(TaskEntity task) {
    var result = task;
    for (final operation in _pending.forTask(task.id)) {
      final body = operation.body;
      result = result.copyWith(
        status: body.containsKey('status')
            ? TaskStatus.fromWire(body['status'] as String?)
            : null,
        priority: body.containsKey('priority')
            ? TaskPriority.fromWire(body['priority'] as String?)
            : null,
        assigneeId: body['assignee_id'] as String?,
        clearAssignee:
            body.containsKey('assignee_id') && body['assignee_id'] == null,
      );
    }
    return result;
  }
}
