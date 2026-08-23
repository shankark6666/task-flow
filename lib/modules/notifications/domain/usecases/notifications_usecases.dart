import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/notifications/domain/entities/notification_entity.dart';
import 'package:task_flow/modules/notifications/domain/repositories/notifications_repository.dart';

class GetNotificationsUseCase {
  final NotificationsRepository _repository;

  GetNotificationsUseCase(this._repository);

  Future<DataSnapshot<List<NotificationEntity>>> call(String userId) =>
      _repository.getNotifications(userId);
}

class MarkNotificationReadUseCase {
  final NotificationsRepository _repository;

  MarkNotificationReadUseCase(this._repository);

  Future<NotificationEntity> call(String notificationId) =>
      _repository.markRead(notificationId);
}
