import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/domain/repositories/projects_repository.dart';

class GetProjectsUseCase {
  final ProjectsRepository _repository;

  GetProjectsUseCase(this._repository);

  Future<DataSnapshot<List<ProjectEntity>>> call(String orgId) =>
      _repository.getProjects(orgId);
}

class GetProjectUseCase {
  final ProjectsRepository _repository;

  GetProjectUseCase(this._repository);

  Future<DataSnapshot<ProjectEntity>> call(String projectId) =>
      _repository.getProject(projectId);
}

class CreateProjectUseCase {
  final ProjectsRepository _repository;

  CreateProjectUseCase(this._repository);

  Future<ProjectEntity> call({
    required String name,
    required String description,
  }) =>
      _repository.createProject(name: name, description: description);
}

class UpdateProjectUseCase {
  final ProjectsRepository _repository;

  UpdateProjectUseCase(this._repository);

  Future<ProjectEntity> call({
    required String projectId,
    required String name,
    required String description,
  }) =>
      _repository.updateProject(
        projectId: projectId,
        name: name,
        description: description,
      );
}

/// Deleting a project takes every task in it. Only an org admin may do that.
///
/// The rule is enforced here — in the business logic — as well as by the
/// backend, so hiding the button in the UI is a convenience rather than the
/// control. A member who reaches this path some other way still gets refused.
class DeleteProjectUseCase {
  final ProjectsRepository _repository;

  DeleteProjectUseCase(this._repository);

  /// `async` on purpose: a caller awaiting this should get a rejected future,
  /// not an exception thrown out of the call itself.
  Future<void> call({required String projectId, required OrgRole role}) async {
    if (!role.canDeleteProject) {
      throw const ForbiddenException(
        'Only an organization admin can delete a project',
      );
    }
    await _repository.deleteProject(projectId);
  }
}
