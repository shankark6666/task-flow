import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/presentation/bloc/projects_bloc.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/mocks.dart';

void main() {
  late MockGetProjectsUseCase getProjects;
  late MockDeleteProjectUseCase deleteProject;

  const orgId = 'org_a1b2c3';
  final projects = [
    buildProject(id: 'proj_1001'),
    buildProject(id: 'proj_1002', name: 'Mobile App v2'),
  ];

  setUpAll(() => registerFallbackValue(OrgRole.member));

  setUp(() {
    getProjects = MockGetProjectsUseCase();
    deleteProject = MockDeleteProjectUseCase();
  });

  ProjectsBloc build() =>
      ProjectsBloc(getProjects, deleteProject, DataChangeBus());

  group('loading', () {
    blocTest<ProjectsBloc, ProjectsState>(
      'goes loading → success when the repository has projects',
      setUp: () => when(() => getProjects(orgId))
          .thenAnswer((_) async => DataSnapshot.fresh(projects)),
      build: build,
      act: (bloc) => bloc.add(const ProjectsRequested(orgId)),
      expect: () => [
        const ProjectsLoading(),
        ProjectsSuccess(projects),
      ],
    );

    blocTest<ProjectsBloc, ProjectsState>(
      'goes loading → empty when there are none, not success with a blank list',
      setUp: () => when(() => getProjects(orgId)).thenAnswer(
        (_) async => const DataSnapshot<List<ProjectEntity>>.fresh([]),
      ),
      build: build,
      act: (bloc) => bloc.add(const ProjectsRequested(orgId)),
      expect: () => [const ProjectsLoading(), const ProjectsEmpty()],
    );

    blocTest<ProjectsBloc, ProjectsState>(
      'goes loading → error, and flags an offline failure as such',
      setUp: () => when(() => getProjects(orgId))
          .thenThrow(const NetworkException()),
      build: build,
      act: (bloc) => bloc.add(const ProjectsRequested(orgId)),
      expect: () => [
        const ProjectsLoading(),
        isA<ProjectsFailure>().having((s) => s.isOffline, 'isOffline', isTrue),
      ],
    );

    blocTest<ProjectsBloc, ProjectsState>(
      'a refresh does not flash the skeleton over data already on screen',
      setUp: () => when(() => getProjects(orgId))
          .thenAnswer((_) async => DataSnapshot.fresh(projects)),
      build: build,
      act: (bloc) => bloc.add(const ProjectsRequested(orgId, isRefresh: true)),
      expect: () => [ProjectsSuccess(projects)],
    );

    blocTest<ProjectsBloc, ProjectsState>(
      'carries the cache flag through so the UI can say the data is stale',
      setUp: () => when(() => getProjects(orgId)).thenAnswer(
        (_) async => DataSnapshot(
          data: projects,
          isFromCache: true,
          cachedAt: DateTime(2026, 2, 20),
        ),
      ),
      build: build,
      act: (bloc) => bloc.add(const ProjectsRequested(orgId)),
      expect: () => [
        const ProjectsLoading(),
        isA<ProjectsSuccess>()
            .having((s) => s.isFromCache, 'isFromCache', isTrue)
            .having((s) => s.cachedAt, 'cachedAt', DateTime(2026, 2, 20)),
      ],
    );
  });

  group('deleting', () {
    blocTest<ProjectsBloc, ProjectsState>(
      'reloads the list and reports success',
      setUp: () {
        when(() => getProjects(orgId))
            .thenAnswer((_) async => DataSnapshot.fresh(projects));
        when(() => deleteProject(
              projectId: any(named: 'projectId'),
              role: any(named: 'role'),
            )).thenAnswer((_) async {});
      },
      build: build,
      seed: () => ProjectsSuccess(projects),
      act: (bloc) => bloc.add(const ProjectDeleteRequested(
        projectId: 'proj_1001',
        orgId: orgId,
        role: OrgRole.orgAdmin,
      )),
      expect: () => [
        isA<ProjectsSuccess>()
            .having((s) => s.busyProjectId, 'busy', 'proj_1001'),
        isA<ProjectsSuccess>().having(
          (s) => s.feedback?.message,
          'feedback',
          'Project deleted',
        ),
      ],
      verify: (_) => verify(
        () => deleteProject(projectId: 'proj_1001', role: OrgRole.orgAdmin),
      ).called(1),
    );

    blocTest<ProjectsBloc, ProjectsState>(
      'a refused delete keeps the list and surfaces the reason',
      setUp: () {
        when(() => getProjects(orgId))
            .thenAnswer((_) async => DataSnapshot.fresh(projects));
        when(() => deleteProject(
              projectId: any(named: 'projectId'),
              role: any(named: 'role'),
            )).thenThrow(
          const ForbiddenException('Only an organization admin can delete a project'),
        );
      },
      build: build,
      seed: () => ProjectsSuccess(projects),
      act: (bloc) => bloc.add(const ProjectDeleteRequested(
        projectId: 'proj_1001',
        orgId: orgId,
        role: OrgRole.member,
      )),
      expect: () => [
        isA<ProjectsSuccess>()
            .having((s) => s.busyProjectId, 'busy', 'proj_1001'),
        isA<ProjectsSuccess>()
            .having((s) => s.projects, 'projects still there', projects)
            .having((s) => s.busyProjectId, 'busy cleared', isNull)
            .having(
              (s) => s.feedback?.message,
              'feedback',
              'Only an organization admin can delete a project',
            )
            .having((s) => s.feedback?.isError, 'isError', isTrue),
      ],
    );
  });
}
