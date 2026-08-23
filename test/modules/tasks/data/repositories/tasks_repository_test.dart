import 'package:flutter_test/flutter_test.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

import '../../../../helpers/test_stack.dart';

/// The offline story, end to end through the real repository, cache, queue and
/// backend — only connectivity is simulated.
void main() {
  late TestStack stack;

  setUp(() async {
    stack = await TestStack.create();
    await stack.signInAsAdmin();
  });

  group('reading', () {
    test('a fresh read is not marked as cached', () async {
      final snapshot =
          await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);

      expect(snapshot.data, isNotEmpty);
      expect(snapshot.isFromCache, isFalse);
      expect(snapshot.cachedAt, isNull);
    });

    test('offline, it serves the last good response and says so', () async {
      final fresh =
          await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);

      await stack.connectivity.setOnline(false);
      final cached =
          await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);

      expect(cached.isFromCache, isTrue);
      expect(cached.cachedAt, isNotNull);
      expect(
        cached.data.map((t) => t.id),
        fresh.data.map((t) => t.id),
      );
    });

    test('offline with nothing cached surfaces the failure instead of lying',
        () async {
      await stack.connectivity.setOnline(false);

      expect(
        () => stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId),
        throwsA(isA<NetworkException>()),
      );
    });
  });

  group('offline mutations', () {
    test('a status change is queued, applied locally, then synced', () async {
      // Visit the task first, the way the UI would, so there is something to
      // patch while offline.
      await stack.tasksRepository.getTask(TestStack.navTaskId);
      await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);

      await stack.connectivity.setOnline(false);
      final optimistic = await stack.tasksRepository.updateTask(
        taskId: TestStack.navTaskId,
        status: TaskStatus.done,
      );

      expect(optimistic.status, TaskStatus.done);
      expect(stack.pendingQueue.length, 1);

      // The list read from cache shows the queued change, not the old value.
      final offlineList =
          await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);
      expect(
        offlineList.data.firstWhere((t) => t.id == TestStack.navTaskId).status,
        TaskStatus.done,
      );

      await stack.connectivity.setOnline(true);
      final result = await stack.syncService.sync();

      expect(result.synced, 1);
      expect(stack.pendingQueue.isEmpty, isTrue);

      final server = await stack.tasksRepository.getTask(TestStack.navTaskId);
      expect(server.data.status, TaskStatus.done);
    });

    test('an edit to the whole task is not queued — the form can retry',
        () async {
      await stack.tasksRepository.getTask(TestStack.navTaskId);
      await stack.connectivity.setOnline(false);

      expect(
        () => stack.tasksRepository.updateTask(
          taskId: TestStack.navTaskId,
          title: 'A new title typed while offline',
        ),
        throwsA(isA<NetworkException>()),
      );
      expect(stack.pendingQueue.isEmpty, isTrue);
    });

    test('an operation the server rejects is dropped, not retried forever',
        () async {
      await stack.tasksRepository.getTask(TestStack.navTaskId);
      await stack.connectivity.setOnline(false);
      await stack.tasksRepository.updateTask(
        taskId: TestStack.navTaskId,
        status: TaskStatus.done,
      );

      // The task disappears while we are offline.
      stack.dataStore
          .collection('tasks')
          .removeWhere((t) => t['id'] == TestStack.navTaskId);

      await stack.connectivity.setOnline(true);
      final result = await stack.syncService.sync();

      expect(result.synced, 0);
      expect(result.dropped, 1);
      expect(stack.pendingQueue.isEmpty, isTrue);
    });
  });

  group('mutations while online', () {
    test('creating a task returns it with a server-assigned id', () async {
      final created = await stack.tasksRepository.createTask(
        projectId: TestStack.websiteProjectId,
        title: 'Write the release notes',
        description: 'Summarise what changed',
        status: TaskStatus.todo,
        priority: TaskPriority.high,
        dueDate: DateTime(2026, 3, 1),
      );

      expect(created.id, isNotEmpty);
      expect(created.priority, TaskPriority.high);
      expect(created.dueDate, DateTime(2026, 3, 1));

      final tasks =
          await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);
      expect(tasks.data.map((t) => t.id), contains(created.id));
    });

    test('deleting removes it from the list', () async {
      await stack.tasksRepository.deleteTask(TestStack.navTaskId);

      final tasks =
          await stack.tasksRepository.getTasks(orgId: TestStack.nimbusOrgId);
      expect(tasks.data.map((t) => t.id), isNot(contains(TestStack.navTaskId)));
    });
  });
}
