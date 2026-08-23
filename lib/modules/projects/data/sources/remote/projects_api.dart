import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/modules/projects/data/models/project_model.dart';

abstract class ProjectsRemoteDataSource {
  Future<List<ProjectModel>> fetchProjects(String orgId);
  Future<ProjectModel> fetchProject(String projectId);
  Future<ProjectModel> createProject(SaveProjectRequest request);
  Future<ProjectModel> updateProject(String projectId, SaveProjectRequest request);
  Future<void> deleteProject(String projectId);
}

class ProjectsApi implements ProjectsRemoteDataSource {
  final ApiClient _client;

  ProjectsApi(this._client);

  @override
  Future<List<ProjectModel>> fetchProjects(String orgId) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.get,
        path: ApiRoutes.projects,
        query: {'org_id': orgId},
      ),
    );
    return response.asList.map(ProjectModel.fromJson).toList();
  }

  @override
  Future<ProjectModel> fetchProject(String projectId) async {
    final response = await _client.send(
      ApiRequest(method: HttpMethod.get, path: ApiRoutes.project(projectId)),
    );
    return ProjectModel.fromJson(response.asMap);
  }

  @override
  Future<ProjectModel> createProject(SaveProjectRequest request) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.post,
        path: ApiRoutes.projects,
        body: request.toJson(),
      ),
    );
    return ProjectModel.fromJson(response.asMap);
  }

  @override
  Future<ProjectModel> updateProject(
    String projectId,
    SaveProjectRequest request,
  ) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.patch,
        path: ApiRoutes.project(projectId),
        body: request.toJson(),
      ),
    );
    return ProjectModel.fromJson(response.asMap);
  }

  @override
  Future<void> deleteProject(String projectId) => _client.send(
        ApiRequest(
          method: HttpMethod.delete,
          path: ApiRoutes.project(projectId),
        ),
      );
}
