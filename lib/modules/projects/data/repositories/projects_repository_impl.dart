import 'package:task_flow/core/cache/local_cache_service.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/projects/data/models/project_model.dart';
import 'package:task_flow/modules/projects/data/sources/remote/projects_api.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/domain/repositories/projects_repository.dart';

/// Reads go through the cache; writes do not.
///
/// A stale list is better than an empty screen, but a mutation that "succeeded"
/// offline would be a lie — those surface the failure so the UI can offer a
/// retry. (The pending-operations queue is where that would change.)
class ProjectsRepositoryImpl implements ProjectsRepository {
  final ProjectsRemoteDataSource _remote;
  final LocalCacheService _cache;

  ProjectsRepositoryImpl(this._remote, this._cache);

  @override
  Future<DataSnapshot<List<ProjectEntity>>> getProjects(String orgId) async {
    final cacheKey = LocalCacheService.projects(orgId);
    try {
      final projects = await _remote.fetchProjects(orgId);
      await _cache.write(cacheKey, projects.map((p) => p.toJson()).toList());
      return DataSnapshot.fresh(projects.map((p) => p.toEntity()).toList());
    } on NetworkException {
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      final rows = (entry.payload as List).cast<Map<String, dynamic>>();
      return DataSnapshot(
        data: rows.map(ProjectModel.fromJson).map((p) => p.toEntity()).toList(),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }

  @override
  Future<DataSnapshot<ProjectEntity>> getProject(String projectId) async {
    final cacheKey = LocalCacheService.project(projectId);
    try {
      final project = await _remote.fetchProject(projectId);
      await _cache.write(cacheKey, project.toJson());
      return DataSnapshot.fresh(project.toEntity());
    } on NetworkException {
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      return DataSnapshot(
        data: ProjectModel.fromJson(
          (entry.payload as Map).cast<String, dynamic>(),
        ).toEntity(),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }

  @override
  Future<ProjectEntity> createProject({
    required String name,
    required String description,
  }) async {
    final created = await _remote.createProject(
      SaveProjectRequest(name: name, description: description),
    );
    return created.toEntity();
  }

  @override
  Future<ProjectEntity> updateProject({
    required String projectId,
    required String name,
    required String description,
  }) async {
    final updated = await _remote.updateProject(
      projectId,
      SaveProjectRequest(name: name, description: description),
    );
    await _cache.write(
      LocalCacheService.project(projectId),
      updated.toJson(),
    );
    return updated.toEntity();
  }

  @override
  Future<void> deleteProject(String projectId) async {
    await _remote.deleteProject(projectId);
    await _cache.remove(LocalCacheService.project(projectId));
  }
}
