import 'package:task_flow/core/network/api_client.dart';
import 'package:task_flow/core/network/api_request.dart';
import 'package:task_flow/core/network/api_routes.dart';
import 'package:task_flow/modules/notifications/data/models/notification_model.dart';

abstract class NotificationsRemoteDataSource {
  Future<List<NotificationModel>> fetchNotifications();
  Future<NotificationModel> markRead(String notificationId);
}

class NotificationsApi implements NotificationsRemoteDataSource {
  final ApiClient _client;

  NotificationsApi(this._client);

  @override
  Future<List<NotificationModel>> fetchNotifications() async {
    final response = await _client.send(
      const ApiRequest(method: HttpMethod.get, path: ApiRoutes.notifications),
    );
    return response.asList.map(NotificationModel.fromJson).toList();
  }

  @override
  Future<NotificationModel> markRead(String notificationId) async {
    final response = await _client.send(
      ApiRequest(
        method: HttpMethod.patch,
        path: ApiRoutes.notificationRead(notificationId),
      ),
    );
    return NotificationModel.fromJson(response.asMap);
  }
}
