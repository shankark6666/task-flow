import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockTasksRepository tasks;
  late MockOrganizationRepository organization;
  late AssignTaskUseCase assignTask;

  const orgId = 'org_a1b2c3';
  final members = [
    buildMember(
      user: buildUser(id: 'user_001', name: 'Ava Thompson'),
      role: OrgRole.orgAdmin,
    ),
    buildMember(user: buildUser(id: 'user_002')),
  ];

  setUp(() {
    tasks = MockTasksRepository();
    organization = MockOrganizationRepository();
    assignTask = AssignTaskUseCase(tasks, organization);

    when(() => organization.getMembers(orgId)).thenAnswer(
      (_) async => DataSnapshot<List<OrgMemberEntity>>.fresh(members),
    );
    when(() => tasks.assignTask(
          taskId: any(named: 'taskId'),
          assigneeId: any(named: 'assigneeId'),
        )).thenAnswer((invocation) async => buildTask(
          assigneeId: invocation.namedArguments[#assigneeId] as String?,
        ));
  });

  group('AssignTaskUseCase', () {
    test('assigns a member of the organization', () async {
      final task = await assignTask(
        taskId: 'task_2002',
        orgId: orgId,
        assigneeId: 'user_002',
      );

      expect(task.assigneeId, 'user_002');
      verify(() => tasks.assignTask(taskId: 'task_2002', assigneeId: 'user_002'))
          .called(1);
    });

    test('refuses someone outside the org, whatever the picker showed',
        () async {
      await expectLater(
        assignTask(
          taskId: 'task_2002',
          orgId: orgId,
          // Elena belongs to Harborlight.
          assigneeId: 'user_005',
        ),
        throwsA(isA<ValidationException>().having(
          (e) => e.fieldErrors,
          'fieldErrors',
          containsPair(
            'assignee_id',
            'That user is not a member of this organization',
          ),
        )),
      );

      verifyNever(() => tasks.assignTask(
            taskId: any(named: 'taskId'),
            assigneeId: any(named: 'assigneeId'),
          ));
    });

    test('unassigning needs no membership check at all', () async {
      final task = await assignTask(
        taskId: 'task_2002',
        orgId: orgId,
        assigneeId: null,
      );

      expect(task.assigneeId, isNull);
      verifyNever(() => organization.getMembers(any()));
    });
  });

  group('UpdateTaskUseCase', () {
    test('passes a status change straight through', () async {
      final repository = MockTasksRepository();
      when(() => repository.updateTask(
            taskId: any(named: 'taskId'),
            status: any(named: 'status'),
          )).thenAnswer((_) async => buildTask(status: TaskStatus.done));

      final updated = await UpdateTaskUseCase(repository)(
        taskId: 'task_2002',
        status: TaskStatus.done,
      );

      expect(updated.status, TaskStatus.done);
    });
  });
}
