import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

part 'task_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class TaskModel {
  final String id;
  final String projectId;
  final String title;
  final String description;
  final String status;
  final String priority;
  final String? assigneeId;

  /// The fixture stores a plain calendar date (`2026-01-05`) with no time or
  /// zone. Parsed as a local date, because a due date is a day, not an instant.
  final DateTime? dueDate;
  final DateTime createdAt;

  const TaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.createdAt,
    this.assigneeId,
    this.dueDate,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) =>
      _$TaskModelFromJson(json);

  Map<String, dynamic> toJson() => _$TaskModelToJson(this);

  TaskEntity toEntity() => TaskEntity(
        id: id,
        projectId: projectId,
        title: title,
        description: description,
        status: TaskStatus.fromWire(status),
        priority: TaskPriority.fromWire(priority),
        assigneeId: assigneeId,
        dueDate: dueDate,
        createdAt: createdAt,
      );
}

/// Create is a full write; every field the endpoint accepts is present.
@JsonSerializable(fieldRename: FieldRename.snake, createFactory: false)
class CreateTaskRequest {
  final String projectId;
  final String title;
  final String description;
  final String status;
  final String priority;
  final String? assigneeId;
  final String? dueDate;

  const CreateTaskRequest({
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.assigneeId,
    this.dueDate,
  });

  Map<String, dynamic> toJson() => _$CreateTaskRequestToJson(this);
}

/// Update is a patch: only the keys present are written, so a status change
/// from a list row cannot accidentally blank out a description.
class UpdateTaskRequest {
  final String? title;
  final String? description;
  final String? status;
  final String? priority;
  final String? dueDate;
  final bool clearDueDate;

  const UpdateTaskRequest({
    this.title,
    this.description,
    this.status,
    this.priority,
    this.dueDate,
    this.clearDueDate = false,
  });

  Map<String, dynamic> toJson() => {
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (status != null) 'status': status,
        if (priority != null) 'priority': priority,
        if (clearDueDate) 'due_date': null else if (dueDate != null) 'due_date': dueDate,
      };
}

/// Assignment is its own endpoint because it is its own permission and its own
/// side effect (it notifies the assignee).
class AssignTaskRequest {
  final String? assigneeId;

  const AssignTaskRequest(this.assigneeId);

  Map<String, dynamic> toJson() => {'assignee_id': assigneeId};
}
