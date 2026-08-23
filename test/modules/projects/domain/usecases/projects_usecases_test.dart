import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';

import '../../../../helpers/mocks.dart';

/// Authorization is business logic, not decoration on a button. These tests
/// prove the rule holds when the UI is not involved at all.
void main() {
  late MockProjectsRepository repository;
  late DeleteProjectUseCase deleteProject;

  setUp(() {
    repository = MockProjectsRepository();
    deleteProject = DeleteProjectUseCase(repository);
    when(() => repository.deleteProject(any())).thenAnswer((_) async {});
  });

  group('DeleteProjectUseCase', () {
    test('lets an org admin through', () async {
      await deleteProject(projectId: 'proj_1001', role: OrgRole.orgAdmin);

      verify(() => repository.deleteProject('proj_1001')).called(1);
    });

    test('refuses a member before the repository is ever called', () async {
      await expectLater(
        deleteProject(projectId: 'proj_1001', role: OrgRole.member),
        throwsA(isA<ForbiddenException>().having(
          (e) => e.message,
          'message',
          'Only an organization admin can delete a project',
        )),
      );

      verifyNever(() => repository.deleteProject(any()));
    });
  });

  group('OrgRole', () {
    test('states its permissions once, so no screen re-derives them', () {
      expect(OrgRole.orgAdmin.canDeleteProject, isTrue);
      expect(OrgRole.orgAdmin.canManageMembers, isTrue);
      expect(OrgRole.member.canDeleteProject, isFalse);
      expect(OrgRole.member.canManageMembers, isFalse);
    });

    test('maps the fixture wire values, defaulting to the safer role', () {
      expect(OrgRole.fromWire('org_admin'), OrgRole.orgAdmin);
      expect(OrgRole.fromWire('member'), OrgRole.member);
      expect(OrgRole.fromWire('something_else'), OrgRole.member);
      expect(OrgRole.fromWire(null), OrgRole.member);
    });
  });
}
