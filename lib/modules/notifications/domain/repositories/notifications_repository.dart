import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/notifications/domain/entities/notification_entity.dart';

abstract class NotificationsRepository {
  Future<DataSnapshot<List<NotificationEntity>>> getNotifications(String userId);
  Future<NotificationEntity> markRead(String notificationId);
}
