import 'package:task_flow/core/cache/local_cache_service.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/models/data_snapshot.dart';
import 'package:task_flow/modules/notifications/data/models/notification_model.dart';
import 'package:task_flow/modules/notifications/data/sources/remote/notifications_api.dart';
import 'package:task_flow/modules/notifications/domain/entities/notification_entity.dart';
import 'package:task_flow/modules/notifications/domain/repositories/notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  final NotificationsRemoteDataSource _remote;
  final LocalCacheService _cache;

  NotificationsRepositoryImpl(this._remote, this._cache);

  @override
  Future<DataSnapshot<List<NotificationEntity>>> getNotifications(
    String userId,
  ) async {
    final cacheKey = LocalCacheService.notifications(userId);
    try {
      final notifications = await _remote.fetchNotifications();
      await _cache.write(cacheKey, notifications.map((n) => n.toJson()).toList());
      return DataSnapshot.fresh(
        notifications.map((n) => n.toEntity()).toList(),
      );
    } on NetworkException {
      final entry = _cache.read(cacheKey);
      if (entry == null) rethrow;
      final rows = (entry.payload as List).cast<Map<String, dynamic>>();
      return DataSnapshot(
        data: rows.map(NotificationModel.fromJson).map((n) => n.toEntity()).toList(),
        isFromCache: true,
        cachedAt: entry.cachedAt,
      );
    }
  }

  @override
  Future<NotificationEntity> markRead(String notificationId) async {
    final updated = await _remote.markRead(notificationId);
    return updated.toEntity();
  }
}
