import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/modules/tasks/data/models/comment_model.dart';
import 'package:task_flow/modules/tasks/data/models/task_model.dart';

abstract class TasksRemoteDataSource {
  /// [projectId] empty means every task in the caller's organization.
  Future<List<TaskModel>> fetchTasks({String projectId});
  Future<TaskModel> fetchTask(String taskId);
  Future<TaskModel> createTask(CreateTaskRequest request);
  Future<TaskModel> updateTask(String taskId, UpdateTaskRequest request);
  Future<TaskModel> assignTask(String taskId, AssignTaskRequest request);
  Future<void> deleteTask(String taskId);
  Future<List<CommentModel>> fetchComments(String taskId);
}

class TasksApi implements TasksRemoteDataSource {
  final ApiClient _client;

  TasksApi(this._client);

  @override
  Future<List<TaskModel>> fetchTasks({String projectId = ''}) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.get,
        path: ApiRoutes.tasks,
        query: {if (projectId.isNotEmpty) 'project_id': projectId},
      ),
    );
    return response.asList.map(TaskModel.fromJson).toList();
  }

  @override
  Future<TaskModel> fetchTask(String taskId) async {
    final response = await _client.send(
      ApiRequest(method: HttpMethod.get, path: ApiRoutes.task(taskId)),
    );
    return TaskModel.fromJson(response.asMap);
  }

  @override
  Future<TaskModel> createTask(CreateTaskRequest request) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.post,
        path: ApiRoutes.tasks,
        body: request.toJson(),
      ),
    );
    return TaskModel.fromJson(response.asMap);
  }

  @override
  Future<TaskModel> updateTask(String taskId, UpdateTaskRequest request) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.patch,
        path: ApiRoutes.task(taskId),
        body: request.toJson(),
      ),
    );
    return TaskModel.fromJson(response.asMap);
  }

  @override
  Future<TaskModel> assignTask(String taskId, AssignTaskRequest request) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.patch,
        path: ApiRoutes.taskAssignee(taskId),
        body: request.toJson(),
      ),
    );
    return TaskModel.fromJson(response.asMap);
  }

  @override
  Future<void> deleteTask(String taskId) => _client.send(
        ApiRequest(method: HttpMethod.delete, path: ApiRoutes.task(taskId)),
      );

  @override
  Future<List<CommentModel>> fetchComments(String taskId) async {
    final response = await _client.send(
      ApiRequest(method: HttpMethod.get, path: ApiRoutes.taskComments(taskId)),
    );
    return response.asList.map(CommentModel.fromJson).toList();
  }
}
