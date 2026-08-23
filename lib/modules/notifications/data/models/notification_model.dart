import 'package:json_annotation/json_annotation.dart';
import 'package:task_flow/modules/notifications/domain/entities/notification_entity.dart';

part 'notification_model.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class NotificationModel {
  final String id;
  final String userId;
  final String type;
  final String? taskId;
  final String message;
  final bool read;
  final DateTime createdAt;

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.message,
    required this.read,
    required this.createdAt,
    this.taskId,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) =>
      _$NotificationModelFromJson(json);

  Map<String, dynamic> toJson() => _$NotificationModelToJson(this);

  NotificationEntity toEntity() => NotificationEntity(
        id: id,
        userId: userId,
        type: NotificationType.fromWire(type),
        taskId: taskId,
        message: message,
        isRead: read,
        createdAt: createdAt,
      );
}
