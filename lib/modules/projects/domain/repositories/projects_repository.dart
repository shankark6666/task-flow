import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';

abstract class ProjectsRepository {
  Future<DataSnapshot<List<ProjectEntity>>> getProjects(String orgId);

  Future<DataSnapshot<ProjectEntity>> getProject(String projectId);

  Future<ProjectEntity> createProject({
    required String name,
    required String description,
  });

  Future<ProjectEntity> updateProject({
    required String projectId,
    required String name,
    required String description,
  });

  Future<void> deleteProject(String projectId);
}
