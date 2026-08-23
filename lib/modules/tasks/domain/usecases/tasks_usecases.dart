import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/domain/repositories/organization_repository.dart';
import 'package:task_flow/modules/tasks/domain/entities/comment_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_filter.dart';
import 'package:task_flow/modules/tasks/domain/repositories/tasks_repository.dart';

class GetTasksUseCase {
  final TasksRepository _repository;

  GetTasksUseCase(this._repository);

  Future<DataSnapshot<List<TaskEntity>>> call({
    required String orgId,
    String projectId = '',
  }) =>
      _repository.getTasks(orgId: orgId, projectId: projectId);
}

class GetTaskUseCase {
  final TasksRepository _repository;

  GetTaskUseCase(this._repository);

  Future<DataSnapshot<TaskEntity>> call(String taskId) =>
      _repository.getTask(taskId);
}

class CreateTaskUseCase {
  final TasksRepository _repository;

  CreateTaskUseCase(this._repository);

  Future<TaskEntity> call({
    required String projectId,
    required String title,
    required String description,
    required TaskStatus status,
    required TaskPriority priority,
    String? assigneeId,
    DateTime? dueDate,
  }) =>
      _repository.createTask(
        projectId: projectId,
        title: title,
        description: description,
        status: status,
        priority: priority,
        assigneeId: assigneeId,
        dueDate: dueDate,
      );
}

class UpdateTaskUseCase {
  final TasksRepository _repository;

  UpdateTaskUseCase(this._repository);

  Future<TaskEntity> call({
    required String taskId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
  }) =>
      _repository.updateTask(
        taskId: taskId,
        title: title,
        description: description,
        status: status,
        priority: priority,
        dueDate: dueDate,
        clearDueDate: clearDueDate,
      );
}

class DeleteTaskUseCase {
  final TasksRepository _repository;

  DeleteTaskUseCase(this._repository);

  Future<void> call(String taskId) => _repository.deleteTask(taskId);
}

/// Assigning work is where org boundaries actually matter.
///
/// The picker only ever lists this organization's members, but that is a UI
/// convenience. The rule is checked here, against the membership list, so an
/// assignment built any other way — a deep link, a replayed offline operation,
/// a test — is refused before it reaches the data layer. The backend refuses it
/// again; neither check is load-bearing on its own.
class AssignTaskUseCase {
  final TasksRepository _tasks;
  final OrganizationRepository _organization;

  AssignTaskUseCase(this._tasks, this._organization);

  Future<TaskEntity> call({
    required String taskId,
    required String orgId,
    required String? assigneeId,
  }) async {
    if (assigneeId != null && assigneeId.isNotEmpty) {
      final members = await _organization.getMembers(orgId);
      final belongsToOrg =
          members.data.any((member) => member.user.id == assigneeId);
      if (!belongsToOrg) {
        throw const ValidationException(
          'That user is not a member of this organization',
          fieldErrors: {
            'assignee_id': 'That user is not a member of this organization',
          },
        );
      }
    }
    return _tasks.assignTask(taskId: taskId, assigneeId: assigneeId);
  }
}

/// Filtering is domain logic, so it is a use case rather than something the
/// BLoC does inline — same rules everywhere, testable without a widget.
class FilterTasksUseCase {
  const FilterTasksUseCase();

  List<TaskEntity> call(List<TaskEntity> tasks, TaskFilter filter) =>
      filter.apply(tasks);
}

class GetTaskCommentsUseCase {
  final TasksRepository _repository;

  GetTaskCommentsUseCase(this._repository);

  Future<DataSnapshot<List<CommentEntity>>> call(String taskId) =>
      _repository.getComments(taskId);
}
