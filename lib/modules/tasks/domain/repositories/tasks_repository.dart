import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/tasks/domain/entities/comment_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

abstract class TasksRepository {
  /// [projectId] empty means every task in the organization.
  Future<DataSnapshot<List<TaskEntity>>> getTasks({
    required String orgId,
    String projectId = '',
  });

  Future<DataSnapshot<TaskEntity>> getTask(String taskId);

  Future<TaskEntity> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskStatus status,
    required TaskPriority priority,
    String? assigneeId,
    DateTime? dueDate,
  });

  Future<TaskEntity> updateTask({
    required String taskId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
    bool clearDueDate = false,
  });

  Future<TaskEntity> assignTask({
    required String taskId,
    required String? assigneeId,
  });

  Future<void> deleteTask(String taskId);

  Future<DataSnapshot<List<CommentEntity>>> getComments(String taskId);
}
