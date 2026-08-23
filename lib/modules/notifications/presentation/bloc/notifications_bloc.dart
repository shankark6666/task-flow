import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/modules/notifications/domain/entities/notification_entity.dart';
import 'package:task_flow/modules/notifications/domain/usecases/notifications_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => const [];
}

class NotificationsRequested extends NotificationsEvent {
  final String userId;
  final bool isRefresh;

  const NotificationsRequested(this.userId, {this.isRefresh = false});

  @override
  List<Object?> get props => [userId, isRefresh];
}

class NotificationRead extends NotificationsEvent {
  final String notificationId;

  const NotificationRead(this.notificationId);

  @override
  List<Object?> get props => [notificationId];
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class NotificationsState extends Equatable {
  const NotificationsState();

  @override
  List<Object?> get props => const [];
}

class NotificationsInitial extends NotificationsState {
  const NotificationsInitial();
}

class NotificationsLoading extends NotificationsState {
  const NotificationsLoading();
}

class NotificationsSuccess extends NotificationsState {
  final List<NotificationEntity> notifications;
  final bool isFromCache;
  final DateTime? cachedAt;

  const NotificationsSuccess(
    this.notifications, {
    this.isFromCache = false,
    this.cachedAt,
  });

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  @override
  List<Object?> get props => [notifications, isFromCache, cachedAt];
}

class NotificationsEmpty extends NotificationsState {
  const NotificationsEmpty();
}

class NotificationsFailure extends NotificationsState {
  final String message;
  final bool isOffline;

  const NotificationsFailure(this.message, {this.isOffline = false});

  @override
  List<Object?> get props => [message, isOffline];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  final GetNotificationsUseCase _getNotifications;
  final MarkNotificationReadUseCase _markRead;

  String _userId = '';

  NotificationsBloc(this._getNotifications, this._markRead)
      : super(const NotificationsInitial()) {
    on<NotificationsRequested>(_onRequested);
    on<NotificationRead>(_onRead);
  }

  Future<void> _onRequested(
    NotificationsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    _userId = event.userId;
    if (!event.isRefresh) emit(const NotificationsLoading());
    await _load(emit);
  }

  Future<void> _onRead(
    NotificationRead event,
    Emitter<NotificationsState> emit,
  ) async {
    final current = state;
    if (current is! NotificationsSuccess) return;

    // Optimistic: marking as read is trivial to reverse and instant feedback
    // matters more than confirmation here.
    emit(NotificationsSuccess(
      [
        for (final notification in current.notifications)
          if (notification.id == event.notificationId)
            NotificationEntity(
              id: notification.id,
              userId: notification.userId,
              type: notification.type,
              taskId: notification.taskId,
              message: notification.message,
              isRead: true,
              createdAt: notification.createdAt,
            )
          else
            notification,
      ],
      isFromCache: current.isFromCache,
      cachedAt: current.cachedAt,
    ));

    try {
      await _markRead(event.notificationId);
    } catch (_) {
      // Reverting would be more disruptive than a stale unread dot; the next
      // refresh reconciles it.
    }
  }

  Future<void> _load(Emitter<NotificationsState> emit) async {
    try {
      final snapshot = await _getNotifications(_userId);
      if (snapshot.data.isEmpty) {
        emit(const NotificationsEmpty());
        return;
      }
      final sorted = [...snapshot.data]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      emit(NotificationsSuccess(
        sorted,
        isFromCache: snapshot.isFromCache,
        cachedAt: snapshot.cachedAt,
      ));
    } catch (error) {
      final api = toApiException(error);
      emit(NotificationsFailure(
        ErrorPresenter.message(api),
        isOffline: ErrorPresenter.isOffline(api),
      ));
    }
  }
}
