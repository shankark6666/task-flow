import 'package:equatable/equatable.dart';

enum TaskStatus {
  todo('todo', 'To do'),
  inProgress('in_progress', 'In progress'),
  review('review', 'In review'),
  done('done', 'Done');

  final String wireValue;
  final String label;

  const TaskStatus(this.wireValue, this.label);

  static TaskStatus fromWire(String? value) => TaskStatus.values
      .firstWhere((s) => s.wireValue == value, orElse: () => TaskStatus.todo);

  bool get isComplete => this == TaskStatus.done;

  /// The status a single tap should move this to — the "advance" affordance on
  /// a list row, so the common case never needs the full editor.
  TaskStatus get next => switch (this) {
        TaskStatus.todo => TaskStatus.inProgress,
        TaskStatus.inProgress => TaskStatus.review,
        TaskStatus.review => TaskStatus.done,
        TaskStatus.done => TaskStatus.todo,
      };
}

enum TaskPriority {
  low('low', 'Low', 0),
  medium('medium', 'Medium', 1),
  high('high', 'High', 2),
  urgent('urgent', 'Urgent', 3);

  final String wireValue;
  final String label;

  /// Sort weight — higher is more urgent.
  final int weight;

  const TaskPriority(this.wireValue, this.label, this.weight);

  static TaskPriority fromWire(String? value) => TaskPriority.values.firstWhere(
        (p) => p.wireValue == value,
        orElse: () => TaskPriority.medium,
      );
}

class TaskEntity extends Equatable {
  final String id;
  final String projectId;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final String? assigneeId;
  final DateTime? dueDate;
  final DateTime createdAt;

  const TaskEntity({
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

  bool get isAssigned => assigneeId != null && assigneeId!.isNotEmpty;

  /// Completed work is never overdue, however late it was. [now] is injectable
  /// so this stays testable without freezing the clock.
  bool isOverdue({DateTime? now}) {
    final due = dueDate;
    if (due == null || status.isComplete) return false;
    final today = now ?? DateTime.now();
    return due.isBefore(DateTime(today.year, today.month, today.day));
  }

  TaskEntity copyWith({
    TaskStatus? status,
    TaskPriority? priority,
    String? assigneeId,
    bool clearAssignee = false,
  }) =>
      TaskEntity(
        id: id,
        projectId: projectId,
        title: title,
        description: description,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        assigneeId: clearAssignee ? null : (assigneeId ?? this.assigneeId),
        dueDate: dueDate,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [
        id,
        projectId,
        title,
        description,
        status,
        priority,
        assigneeId,
        dueDate,
        createdAt,
      ];
}
