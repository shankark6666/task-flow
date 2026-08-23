import 'package:equatable/equatable.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

/// How a set of tasks breaks down by status — the project detail header, and
/// the dashboard's headline numbers.
class TaskSummary extends Equatable {
  final Map<TaskStatus, int> countsByStatus;
  final int overdueCount;

  const TaskSummary({required this.countsByStatus, required this.overdueCount});

  factory TaskSummary.from(List<TaskEntity> tasks, {DateTime? now}) {
    final counts = {for (final status in TaskStatus.values) status: 0};
    var overdue = 0;
    for (final task in tasks) {
      counts[task.status] = (counts[task.status] ?? 0) + 1;
      if (task.isOverdue(now: now)) overdue++;
    }
    return TaskSummary(countsByStatus: counts, overdueCount: overdue);
  }

  int of(TaskStatus status) => countsByStatus[status] ?? 0;

  int get total => countsByStatus.values.fold(0, (sum, count) => sum + count);

  int get completed => of(TaskStatus.done);

  /// 0.0–1.0. An empty project reads as 0, not as complete.
  double get completionRatio => total == 0 ? 0 : completed / total;

  @override
  List<Object?> get props => [countsByStatus, overdueCount];
}
