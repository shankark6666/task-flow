import 'package:equatable/equatable.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

/// The task list's filter, and the logic that applies it.
///
/// Filtering is a domain rule, not a widget detail: it lives here so it can be
/// unit-tested without a widget tree, and so the list, the project detail
/// screen and any future saved-view feature all filter identically.
class TaskFilter extends Equatable {
  /// Empty means "any" for each of these — an empty set is not an empty result.
  final Set<TaskStatus> statuses;
  final Set<TaskPriority> priorities;
  final Set<String> assigneeIds;

  /// Matches tasks with no assignee. Distinct from [assigneeIds] because
  /// "nobody" is a real answer, not the absence of a filter.
  final bool includeUnassigned;

  final DateTime? dueFrom;
  final DateTime? dueTo;
  final String query;

  const TaskFilter({
    this.statuses = const {},
    this.priorities = const {},
    this.assigneeIds = const {},
    this.includeUnassigned = false,
    this.dueFrom,
    this.dueTo,
    this.query = '',
  });

  static const empty = TaskFilter();

  bool get isActive =>
      statuses.isNotEmpty ||
      priorities.isNotEmpty ||
      assigneeIds.isNotEmpty ||
      includeUnassigned ||
      dueFrom != null ||
      dueTo != null ||
      query.trim().isNotEmpty;

  int get activeCriteriaCount => [
        statuses.isNotEmpty,
        priorities.isNotEmpty,
        assigneeIds.isNotEmpty || includeUnassigned,
        dueFrom != null || dueTo != null,
        query.trim().isNotEmpty,
      ].where((active) => active).length;

  List<TaskEntity> apply(List<TaskEntity> tasks) =>
      tasks.where(matches).toList();

  bool matches(TaskEntity task) {
    if (statuses.isNotEmpty && !statuses.contains(task.status)) return false;
    if (priorities.isNotEmpty && !priorities.contains(task.priority)) {
      return false;
    }

    if (assigneeIds.isNotEmpty || includeUnassigned) {
      final matchesAssignee =
          task.assigneeId != null && assigneeIds.contains(task.assigneeId);
      final matchesUnassigned = includeUnassigned && !task.isAssigned;
      if (!matchesAssignee && !matchesUnassigned) return false;
    }

    if (dueFrom != null || dueTo != null) {
      final due = task.dueDate;
      // A task with no due date cannot satisfy a date range.
      if (due == null) return false;
      if (dueFrom != null && due.isBefore(_startOfDay(dueFrom!))) return false;
      if (dueTo != null && due.isAfter(_endOfDay(dueTo!))) return false;
    }

    final trimmed = query.trim().toLowerCase();
    if (trimmed.isNotEmpty) {
      final haystack = '${task.title} ${task.description}'.toLowerCase();
      if (!haystack.contains(trimmed)) return false;
    }

    return true;
  }

  TaskFilter copyWith({
    Set<TaskStatus>? statuses,
    Set<TaskPriority>? priorities,
    Set<String>? assigneeIds,
    bool? includeUnassigned,
    DateTime? dueFrom,
    DateTime? dueTo,
    String? query,
    bool clearDueFrom = false,
    bool clearDueTo = false,
  }) =>
      TaskFilter(
        statuses: statuses ?? this.statuses,
        priorities: priorities ?? this.priorities,
        assigneeIds: assigneeIds ?? this.assigneeIds,
        includeUnassigned: includeUnassigned ?? this.includeUnassigned,
        dueFrom: clearDueFrom ? null : (dueFrom ?? this.dueFrom),
        dueTo: clearDueTo ? null : (dueTo ?? this.dueTo),
        query: query ?? this.query,
      );

  static DateTime _startOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime _endOfDay(DateTime date) =>
      DateTime(date.year, date.month, date.day, 23, 59, 59);

  @override
  List<Object?> get props => [
        statuses,
        priorities,
        assigneeIds,
        includeUnassigned,
        dueFrom,
        dueTo,
        query,
      ];
}
