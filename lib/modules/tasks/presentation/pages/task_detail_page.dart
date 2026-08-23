import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/core/widgets/confirm_dialog.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/core/widgets/status_pill.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/comment_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/task_detail_bloc.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/assignee_picker_sheet.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_visuals.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

class TaskDetailPage extends StatelessWidget {
  final String taskId;

  const TaskDetailPage({super.key, required this.taskId});

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => BlocProvider(
          create: (_) => sl<TaskDetailBloc>()
            ..add(TaskDetailRequested(taskId: taskId, orgId: session.orgId)),
          child: _TaskDetailView(taskId: taskId, session: session),
        ),
      );
}

class _TaskDetailView extends StatelessWidget {
  final String taskId;
  final AuthSession session;

  const _TaskDetailView({required this.taskId, required this.session});

  Future<void> _refresh(BuildContext context) async {
    context.read<TaskDetailBloc>().add(TaskDetailRequested(
          taskId: taskId,
          orgId: session.orgId,
          isRefresh: true,
        ));
  }

  Future<void> _pickAssignee(
    BuildContext context,
    TaskDetailSuccess state,
  ) async {
    final bloc = context.read<TaskDetailBloc>();
    final selection = await AssigneePickerSheet.show(
      context,
      members: state.members,
      selectedUserId: state.task.assigneeId,
    );
    if (selection == null) return;
    bloc.add(TaskDetailAssigneeChanged(selection.userId));
  }

  Future<void> _confirmDelete(BuildContext context, TaskEntity task) async {
    final bloc = context.read<TaskDetailBloc>();
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete this task?',
      message: '"${task.title}" will be removed permanently.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;
    bloc.add(const TaskDetailDeleteRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TaskDetailBloc, TaskDetailState>(
      listenWhen: (previous, current) =>
          (current.feedback != null && previous.feedback != current.feedback) ||
          (current is TaskDetailSuccess && current.isDeleted),
      listener: (context, state) {
        if (state.feedback != null) {
          showAppSnackBar(
            context,
            state.feedback!.message,
            isError: state.feedback!.isError,
          );
        }
        if (state is TaskDetailSuccess && state.isDeleted) {
          sl<AppState>().pop();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Task'),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => sl<AppState>().pop(),
            ),
            actions: [
              if (state is TaskDetailSuccess) ...[
                IconButton(
                  tooltip: 'Edit task',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => sl<AppState>().goTo(
                    AppLink.toTaskForm(
                      projectId: state.task.projectId,
                      taskId: state.task.id,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete task',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _confirmDelete(context, state.task),
                ),
              ],
            ],
          ),
          body: switch (state) {
            TaskDetailInitial() || TaskDetailLoading() => const CenteredLoader(),
            TaskDetailFailure(:final message, :final isOffline) =>
              RefreshableMessage(
                onRefresh: () => _refresh(context),
                child: ErrorView(
                  message: message,
                  isOffline: isOffline,
                  onRetry: () => _refresh(context),
                ),
              ),
            TaskDetailSuccess() => _content(context, state),
          },
        );
      },
    );
  }

  Widget _content(BuildContext context, TaskDetailSuccess state) {
    final theme = Theme.of(context);
    final task = state.task;

    return Column(
      children: [
        if (state.isFromCache) StaleDataNotice(cachedAt: state.cachedAt),
        if (state.isBusy) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _refresh(context),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Spacing.base),
              children: [
                Text(task.title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: Spacing.sm),
                if (task.description.isNotEmpty)
                  Text(
                    task.description,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: Spacing.lg),

                // ── Status ────────────────────────────────────────────────
                _FieldLabel('Status'),
                Wrap(
                  spacing: Spacing.sm,
                  runSpacing: Spacing.sm,
                  children: [
                    for (final status in TaskStatus.values)
                      ChoiceChip(
                        avatar: Icon(status.icon, size: 16),
                        label: Text(status.label),
                        selected: task.status == status,
                        onSelected: state.isBusy
                            ? null
                            : (_) => context
                                .read<TaskDetailBloc>()
                                .add(TaskDetailStatusChanged(status)),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),

                // ── Priority ──────────────────────────────────────────────
                _FieldLabel('Priority'),
                Wrap(
                  spacing: Spacing.sm,
                  runSpacing: Spacing.sm,
                  children: [
                    for (final priority in TaskPriority.values)
                      ChoiceChip(
                        label: Text(priority.label),
                        selected: task.priority == priority,
                        onSelected: state.isBusy
                            ? null
                            : (_) => context
                                .read<TaskDetailBloc>()
                                .add(TaskDetailPriorityChanged(priority)),
                      ),
                  ],
                ),
                const SizedBox(height: Spacing.lg),

                // ── Assignee ──────────────────────────────────────────────
                _FieldLabel('Assignee'),
                Card(
                  child: ListTile(
                    leading: UserAvatar(user: state.assignee, size: 40),
                    title: Text(state.assignee?.name ?? 'Unassigned'),
                    subtitle: Text(
                      state.assignee?.email ?? 'Nobody owns this task yet',
                    ),
                    trailing: TextButton(
                      onPressed: state.isBusy
                          ? null
                          : () => _pickAssignee(context, state),
                      child: Text(state.assignee == null ? 'Assign' : 'Change'),
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.lg),

                // ── Meta ──────────────────────────────────────────────────
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.base),
                    child: Column(
                      children: [
                        _MetaRow(
                          icon: Icons.event_outlined,
                          label: 'Due date',
                          value: task.dueDate == null
                              ? 'No due date'
                              : AppDateFormat.full(task.dueDate!),
                          isAlert: task.isOverdue(),
                        ),
                        const Divider(height: Spacing.lg),
                        _MetaRow(
                          icon: Icons.schedule_rounded,
                          label: 'Created',
                          value: AppDateFormat.full(task.createdAt),
                        ),
                        const Divider(height: Spacing.lg),
                        _MetaRow(
                          icon: Icons.folder_outlined,
                          label: 'Project',
                          value: 'Open project',
                          onTap: () => sl<AppState>().goTo(
                            AppLink.toProjectDetail(projectId: task.projectId),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.lg),

                // ── Comments ──────────────────────────────────────────────
                Row(
                  children: [
                    Text('Comments', style: theme.textTheme.titleMedium),
                    const SizedBox(width: Spacing.sm),
                    StatusPill(
                      label: '${state.comments.length}',
                      tone: StatusTone.neutral,
                      dense: true,
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.md),
                if (state.comments.isEmpty)
                  Text(
                    'No comments on this task.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final comment in state.comments)
                    _CommentTile(
                      comment: comment,
                      authorName: state.authorOf(comment)?.name ?? 'Someone',
                      author: state.authorOf(comment),
                    ),
                const SizedBox(height: Spacing.xl),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.sm),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isAlert;
  final VoidCallback? onTap;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.isAlert = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Row(
      children: [
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: Spacing.md),
        Text(
          label,
          style: theme.textTheme.bodyMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isAlert ? theme.colorScheme.error : null,
              fontWeight: FontWeight.w600,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: Spacing.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ],
    );

    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

class _CommentTile extends StatelessWidget {
  final CommentEntity comment;
  final String authorName;
  final UserEntity? author;

  const _CommentTile({
    required this.comment,
    required this.authorName,
    required this.author,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Spacing.base),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(user: author, size: 32),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(authorName, style: theme.textTheme.titleSmall),
                    const SizedBox(width: Spacing.sm),
                    Text(
                      AppDateFormat.timeAgo(comment.createdAt),
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Spacing.xs),
                Text(comment.body, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
