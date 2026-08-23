import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/notifications/domain/entities/notification_entity.dart';
import 'package:task_flow/modules/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The assignment inbox. Tapping an item opens the task it refers to and marks
/// it read on the way — which is what "I saw this" actually means.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => BlocProvider(
          create: (_) => sl<NotificationsBloc>()
            ..add(NotificationsRequested(session.userId)),
          child: _NotificationsView(session: session),
        ),
      );
}

class _NotificationsView extends StatelessWidget {
  final AuthSession session;

  const _NotificationsView({required this.session});

  Future<void> _refresh(BuildContext context) async {
    context
        .read<NotificationsBloc>()
        .add(NotificationsRequested(session.userId, isRefresh: true));
  }

  void _open(BuildContext context, NotificationEntity notification) {
    if (!notification.isRead) {
      context.read<NotificationsBloc>().add(NotificationRead(notification.id));
    }
    final taskId = notification.taskId;
    if (taskId != null) {
      sl<AppState>().goTo(AppLink.toTaskDetail(taskId: taskId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Inbox',
      destination: AppDestination.inbox,
      body: BlocBuilder<NotificationsBloc, NotificationsState>(
        builder: (context, state) => switch (state) {
          NotificationsInitial() ||
          NotificationsLoading() =>
            const ListLoadingView(itemHeight: 72),
          NotificationsFailure(:final message, :final isOffline) =>
            RefreshableMessage(
              onRefresh: () => _refresh(context),
              child: ErrorView(
                message: message,
                isOffline: isOffline,
                onRetry: () => _refresh(context),
              ),
            ),
          NotificationsEmpty() => RefreshableMessage(
              onRefresh: () => _refresh(context),
              child: const EmptyView(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications',
                message:
                    "When someone assigns you a task, it'll show up here.",
              ),
            ),
          NotificationsSuccess(
            :final notifications,
            :final isFromCache,
            :final cachedAt,
          ) =>
            Column(
              children: [
                if (isFromCache) StaleDataNotice(cachedAt: cachedAt),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => _refresh(context),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: notifications.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) => _NotificationTile(
                        notification: notifications[index],
                        onTap: () => _open(context, notifications[index]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationEntity notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unread = !notification.isRead;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: Spacing.base,
        vertical: Spacing.xs,
      ),
      leading: Container(
        height: 40,
        width: 40,
        decoration: BoxDecoration(
          color: unread
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.assignment_ind_outlined,
          size: 20,
          color: unread
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      title: Text(
        notification.message,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      subtitle: Text(
        AppDateFormat.timeAgo(notification.createdAt),
        style: theme.textTheme.labelMedium
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      trailing: unread
          ? Container(
              height: 9,
              width: 9,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}
