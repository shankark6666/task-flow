import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_filter.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';

import '../../../../helpers/fixtures.dart';

void main() {
  final tasks = [
    buildTask(
      id: 'task_1',
      title: 'Fix broken contact form',
      description: 'Submissions fail silently on Safari',
      status: TaskStatus.todo,
      priority: TaskPriority.urgent,
      assigneeId: 'user_002',
      dueDate: DateTime(2026, 1, 8),
    ),
    buildTask(
      id: 'task_2',
      title: 'Build responsive nav component',
      description: 'Header with a mobile drawer',
      status: TaskStatus.inProgress,
      priority: TaskPriority.high,
      assigneeId: 'user_003',
      dueDate: DateTime(2026, 1, 20),
    ),
    buildTask(
      id: 'task_3',
      title: 'SEO audit',
      description: 'Technical audit before launch',
      status: TaskStatus.todo,
      priority: TaskPriority.low,
      dueDate: DateTime(2026, 2),
    ),
    buildTask(
      id: 'task_4',
      title: 'Write homepage copy',
      description: 'Hero, features and footer',
      status: TaskStatus.done,
      priority: TaskPriority.medium,
      assigneeId: 'user_002',
    ),
  ];

  group('TaskFilter', () {
    test('an empty filter is inactive and keeps everything', () {
      expect(TaskFilter.empty.isActive, isFalse);
      expect(TaskFilter.empty.apply(tasks), hasLength(4));
    });

    test('filters by status, treating the set as "any of"', () {
      final filter = TaskFilter(statuses: {TaskStatus.todo, TaskStatus.done});
      expect(
        filter.apply(tasks).map((t) => t.id),
        ['task_1', 'task_3', 'task_4'],
      );
    });

    test('filters by priority', () {
      const filter = TaskFilter(priorities: {TaskPriority.urgent});
      expect(filter.apply(tasks).single.id, 'task_1');
    });

    test('filters by assignee', () {
      const filter = TaskFilter(assigneeIds: {'user_002'});
      expect(filter.apply(tasks).map((t) => t.id), ['task_1', 'task_4']);
    });

    test('unassigned is its own criterion, not the absence of one', () {
      const filter = TaskFilter(includeUnassigned: true);
      expect(filter.apply(tasks).single.id, 'task_3');
    });

    test('assignee and unassigned combine as a union', () {
      const filter = TaskFilter(
        assigneeIds: {'user_003'},
        includeUnassigned: true,
      );
      expect(filter.apply(tasks).map((t) => t.id), ['task_2', 'task_3']);
    });

    test('filters by due-date range, inclusive at both ends', () {
      final filter = TaskFilter(
        dueFrom: DateTime(2026, 1, 8),
        dueTo: DateTime(2026, 1, 20),
      );
      expect(filter.apply(tasks).map((t) => t.id), ['task_1', 'task_2']);
    });

    test('a task with no due date cannot satisfy a date range', () {
      final filter = TaskFilter(dueFrom: DateTime(2020), dueTo: DateTime(2030));
      expect(filter.apply(tasks).map((t) => t.id), isNot(contains('task_4')));
    });

    test('search matches title and description, case-insensitively', () {
      expect(
        const TaskFilter(query: 'NAV').apply(tasks).single.id,
        'task_2',
      );
      expect(
        const TaskFilter(query: 'technical audit').apply(tasks).single.id,
        'task_3',
      );
    });

    test('criteria combine as AND', () {
      const filter = TaskFilter(
        statuses: {TaskStatus.todo},
        assigneeIds: {'user_002'},
      );
      expect(filter.apply(tasks).single.id, 'task_1');
    });

    test('a filter that matches nothing returns an empty list, not everything',
        () {
      const filter = TaskFilter(
        statuses: {TaskStatus.review},
        priorities: {TaskPriority.urgent},
      );
      expect(filter.apply(tasks), isEmpty);
    });

    test('counts its active criteria for the filter badge', () {
      const filter = TaskFilter(
        statuses: {TaskStatus.todo},
        priorities: {TaskPriority.low},
        query: 'seo',
      );
      expect(filter.activeCriteriaCount, 3);
    });

    test('copyWith can clear the dates it cannot clear by passing null', () {
      final filter = TaskFilter(
        dueFrom: DateTime(2026),
        dueTo: DateTime(2026, 2),
      );
      final cleared = filter.copyWith(clearDueFrom: true, clearDueTo: true);
      expect(cleared.dueFrom, isNull);
      expect(cleared.dueTo, isNull);
      expect(cleared.isActive, isFalse);
    });
  });

  group('FilterTasksUseCase', () {
    test('delegates to the filter, so the rule has one home', () {
      const useCase = FilterTasksUseCase();
      const filter = TaskFilter(statuses: {TaskStatus.done});
      expect(useCase(tasks, filter), filter.apply(tasks));
    });
  });

  group('TaskEntity.isOverdue', () {
    test('is true for a past due date on open work', () {
      final task = buildTask(dueDate: DateTime(2026, 1, 8));
      expect(task.isOverdue(now: DateTime(2026, 1, 9)), isTrue);
    });

    test('is false on the due date itself', () {
      final task = buildTask(dueDate: DateTime(2026, 1, 8));
      expect(task.isOverdue(now: DateTime(2026, 1, 8, 23)), isFalse);
    });

    test('completed work is never overdue', () {
      final task = buildTask(
        status: TaskStatus.done,
        dueDate: DateTime(2020),
      );
      expect(task.isOverdue(now: DateTime(2026)), isFalse);
    });

    test('a task with no due date is never overdue', () {
      expect(buildTask().isOverdue(now: DateTime(2030)), isFalse);
    });
  });

  group('TaskStatus.next', () {
    test('walks the workflow and wraps at the end', () {
      expect(TaskStatus.todo.next, TaskStatus.inProgress);
      expect(TaskStatus.inProgress.next, TaskStatus.review);
      expect(TaskStatus.review.next, TaskStatus.done);
      expect(TaskStatus.done.next, TaskStatus.todo);
    });
  });
}
