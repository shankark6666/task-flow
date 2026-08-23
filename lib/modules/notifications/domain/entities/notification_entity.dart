import 'package:equatable/equatable.dart';

enum NotificationType {
  taskAssigned('task_assigned'),
  unknown('unknown');

  final String wireValue;

  const NotificationType(this.wireValue);

  static NotificationType fromWire(String? value) =>
      NotificationType.values.firstWhere(
        (type) => type.wireValue == value,
        orElse: () => NotificationType.unknown,
      );
}

class NotificationEntity extends Equatable {
  final String id;
  final String userId;
  final NotificationType type;
  final String? taskId;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  const NotificationEntity({
    required this.id,
    required this.userId,
    required this.type,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.taskId,
  });

  @override
  List<Object?> get props =>
      [id, userId, type, taskId, message, isRead, createdAt];
}
