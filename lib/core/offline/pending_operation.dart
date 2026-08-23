import 'package:task_flow/core/network/api_request.dart';

/// A mutation that was made while offline and still has to reach the server.
///
/// It carries both the request to replay and the fields it changed, because the
/// app has to show the change immediately — a status the user moved should not
/// snap back the moment the list reloads from cache.
class PendingOperation {
  final String id;
  final String taskId;
  final HttpMethod method;
  final String path;
  final Map<String, dynamic> body;
  final DateTime createdAt;

  const PendingOperation({
    required this.id,
    required this.taskId,
    required this.method,
    required this.path,
    required this.body,
    required this.createdAt,
  });

  ApiRequest toRequest() =>
      ApiRequest(method: method, path: path, body: body);

  Map<String, dynamic> toJson() => {
        'id': id,
        'task_id': taskId,
        'method': method.name,
        'path': path,
        'body': body,
        'created_at': createdAt.toIso8601String(),
      };

  factory PendingOperation.fromJson(Map<String, dynamic> json) =>
      PendingOperation(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        method: HttpMethod.values.firstWhere(
          (m) => m.name == json['method'],
          orElse: () => HttpMethod.patch,
        ),
        path: json['path'] as String,
        body: (json['body'] as Map).cast<String, dynamic>(),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
