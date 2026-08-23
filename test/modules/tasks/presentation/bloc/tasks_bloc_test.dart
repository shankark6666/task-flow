import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_filter.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/tasks_bloc.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockGetTasksUseCase getTasks;
  late MockUpdateTaskUseCase updateTask;
  late MockDeleteTaskUseCase deleteTask;

  const orgId = 'org_a1b2c3';
  final tasks = [
    buildTask(id: 'task_1', title: 'Fix broken contact form'),
    buildTask(
      id: 'task_2',
      title: 'SEO audit',
      status: TaskStatus.done,
      description: 'Technical audit',
    ),
  ];

  setUpAll(() {
    registerFallbackValue(TaskStatus.todo);
    registerFallbackValue(TaskPriority.low);
  });

  setUp(() {
    getTasks = MockGetTasksUseCase();
    updateTask = MockUpdateTaskUseCase();
    deleteTask = MockDeleteTaskUseCase();
  });

  TasksBloc build() => TasksBloc(
        getTasks,
        updateTask,
        deleteTask,
        const FilterTasksUseCase(),
        DataChangeBus(),
      );

  void stubTasks([List<TaskEntity>? result]) {
    when(() => getTasks(
          orgId: any(named: 'orgId'),
          projectId: any(named: 'projectId'),
        )).thenAnswer((_) async => DataSnapshot.fresh(result ?? tasks));
  }

  group('the five states', () {
    test('starts at initial', () {
      expect(build().state, isA<TasksInitial>());
    });

    blocTest<TasksBloc, TasksState>(
      'loading → success',
      setUp: stubTasks,
      build: build,
      act: (bloc) => bloc.add(const TasksRequested(orgId: orgId)),
      expect: () => [
        const TasksLoading(),
        isA<TasksSuccess>()
            .having((s) => s.visibleTasks, 'visible', tasks)
            .having((s) => s.allTasks, 'all', tasks),
      ],
    );

    blocTest<TasksBloc, TasksState>(
      'loading → empty, and says the project simply has no tasks',
      setUp: () => stubTasks([]),
      build: build,
      act: (bloc) => bloc.add(const TasksRequested(orgId: orgId)),
      expect: () => [
        const TasksLoading(),
        isA<TasksEmpty>()
            .having((s) => s.isFilteredOut, 'isFilteredOut', isFalse),
      ],
    );

    blocTest<TasksBloc, TasksState>(
      'loading → error',
      setUp: () => when(() => getTasks(
            orgId: any(named: 'orgId'),
            projectId: any(named: 'projectId'),
          )).thenThrow(const ServerException()),
      build: build,
      act: (bloc) => bloc.add(const TasksRequested(orgId: orgId)),
      expect: () => [
        const TasksLoading(),
        isA<TasksFailure>().having((s) => s.isOffline, 'isOffline', isFalse),
      ],
    );
  });

  group('filtering', () {
    blocTest<TasksBloc, TasksState>(
      'filters in memory, without asking the data layer again',
      setUp: stubTasks,
      build: build,
      act: (bloc) async {
        bloc.add(const TasksRequested(orgId: orgId));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const TasksFilterChanged(TaskFilter(query: 'SEO')));
      },
      skip: 2,
      expect: () => [
        isA<TasksSuccess>()
            .having((s) => s.visibleTasks.map((t) => t.id), 'visible', ['task_2'])
            .having((s) => s.allTasks, 'all kept', tasks),
      ],
      verify: (_) => verify(() => getTasks(
            orgId: any(named: 'orgId'),
            projectId: any(named: 'projectId'),
          )).called(1),
    );

    blocTest<TasksBloc, TasksState>(
      'a filter that hides everything is empty-because-filtered, not empty',
      setUp: stubTasks,
      build: build,
      act: (bloc) async {
        bloc.add(const TasksRequested(orgId: orgId));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const TasksFilterChanged(TaskFilter(query: 'nothing matches')));
      },
      skip: 2,
      expect: () => [
        isA<TasksEmpty>()
            .having((s) => s.isFilteredOut, 'isFilteredOut', isTrue),
      ],
    );

    blocTest<TasksBloc, TasksState>(
      'keeps the filter applied across a refresh',
      setUp: stubTasks,
      build: build,
      act: (bloc) async {
        bloc.add(const TasksRequested(orgId: orgId));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const TasksFilterChanged(TaskFilter(query: 'SEO')));
        await Future<void>.delayed(Duration.zero);
        bloc.add(const TasksRequested(orgId: orgId, isRefresh: true));
      },
      // The refreshed state is identical to the filtered one, so nothing new is
      // emitted — which is the point: a refresh must not silently widen the
      // list back out. The assertion is on where the bloc ended up.
      skip: 3,
      expect: () => <TasksState>[],
      verify: (bloc) {
        final state = bloc.state as TasksSuccess;
        expect(state.visibleTasks.map((t) => t.id), ['task_2']);
        expect(state.filter.query, 'SEO');
      },
    );
  });

  group('status updates', () {
    blocTest<TasksBloc, TasksState>(
      'marks the row busy, then reloads and confirms',
      setUp: () {
        stubTasks();
        when(() => updateTask(
              taskId: any(named: 'taskId'),
              status: any(named: 'status'),
            )).thenAnswer((_) async => buildTask(status: TaskStatus.inProgress));
      },
      build: build,
      seed: () => TasksSuccess(
        allTasks: tasks,
        visibleTasks: tasks,
        filter: TaskFilter.empty,
      ),
      act: (bloc) => bloc.add(const TaskStatusUpdated(
        taskId: 'task_1',
        status: TaskStatus.inProgress,
      )),
      expect: () => [
        isA<TasksSuccess>().having((s) => s.busyTaskId, 'busy', 'task_1'),
        isA<TasksSuccess>().having(
          (s) => s.feedback?.message,
          'feedback',
          'Moved to In progress',
        ),
      ],
      verify: (_) => verify(() => updateTask(
            taskId: 'task_1',
            status: TaskStatus.inProgress,
          )).called(1),
    );

    blocTest<TasksBloc, TasksState>(
      'a failed update leaves the list intact and reports the error',
      setUp: () {
        stubTasks();
        when(() => updateTask(
              taskId: any(named: 'taskId'),
              status: any(named: 'status'),
            )).thenThrow(const NotFoundException('Task task_1 could not be found'));
      },
      build: build,
      seed: () => TasksSuccess(
        allTasks: tasks,
        visibleTasks: tasks,
        filter: TaskFilter.empty,
      ),
      act: (bloc) => bloc.add(const TaskStatusUpdated(
        taskId: 'task_1',
        status: TaskStatus.done,
      )),
      expect: () => [
        isA<TasksSuccess>().having((s) => s.busyTaskId, 'busy', 'task_1'),
        isA<TasksSuccess>()
            .having((s) => s.visibleTasks, 'list intact', tasks)
            .having((s) => s.busyTaskId, 'busy cleared', isNull)
            .having((s) => s.feedback?.isError, 'isError', isTrue),
      ],
    );
  });

  group('deleting', () {
    blocTest<TasksBloc, TasksState>(
      'removes the task and refreshes',
      setUp: () {
        when(() => deleteTask(any())).thenAnswer((_) async {});
        when(() => getTasks(
              orgId: any(named: 'orgId'),
              projectId: any(named: 'projectId'),
            )).thenAnswer((_) async => DataSnapshot.fresh([tasks.first]));
      },
      build: build,
      seed: () => TasksSuccess(
        allTasks: tasks,
        visibleTasks: tasks,
        filter: TaskFilter.empty,
      ),
      act: (bloc) => bloc.add(const TaskDeleted('task_2')),
      expect: () => [
        isA<TasksSuccess>().having((s) => s.busyTaskId, 'busy', 'task_2'),
        isA<TasksSuccess>()
            .having((s) => s.visibleTasks, 'reloaded', [tasks.first])
            .having((s) => s.feedback?.message, 'feedback', 'Task deleted'),
      ],
    );
  });
}
