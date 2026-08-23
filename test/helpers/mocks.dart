import 'package:mocktail/mocktail.dart';
import 'package:task_flow/modules/auth/domain/repositories/auth_repository.dart';
import 'package:task_flow/modules/notifications/domain/repositories/notifications_repository.dart';
import 'package:task_flow/modules/organization/domain/repositories/organization_repository.dart';
import 'package:task_flow/modules/projects/domain/repositories/projects_repository.dart';
import 'package:task_flow/modules/tasks/domain/repositories/tasks_repository.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';
import 'package:task_flow/modules/organization/domain/usecases/organization_usecases.dart';
import 'package:task_flow/modules/auth/domain/usecases/auth_usecases.dart';

/// Mocks of the *interfaces*, never of the implementations.
///
/// That is the point of having repository abstractions at all: a BLoC test can
/// state "the repository fails with a 404" without a data source, a client, or
/// any knowledge of where bytes come from.
class MockAuthRepository extends Mock implements AuthRepository {}

class MockProjectsRepository extends Mock implements ProjectsRepository {}

class MockTasksRepository extends Mock implements TasksRepository {}

class MockOrganizationRepository extends Mock
    implements OrganizationRepository {}

class MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

// Use cases are mocked where a BLoC composes several of them and the test only
// cares about one.
class MockGetProjectsUseCase extends Mock implements GetProjectsUseCase {}

class MockDeleteProjectUseCase extends Mock implements DeleteProjectUseCase {}

class MockGetTasksUseCase extends Mock implements GetTasksUseCase {}

class MockUpdateTaskUseCase extends Mock implements UpdateTaskUseCase {}

class MockDeleteTaskUseCase extends Mock implements DeleteTaskUseCase {}

class MockGetOrgMembersUseCase extends Mock implements GetOrgMembersUseCase {}

class MockRestoreSessionUseCase extends Mock implements RestoreSessionUseCase {}

class MockLogoutUseCase extends Mock implements LogoutUseCase {}
