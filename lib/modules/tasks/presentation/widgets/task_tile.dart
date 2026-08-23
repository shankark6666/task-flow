import 'package:flutter/material.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/widgets/status_pill.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_visuals.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// One task in a list: what it is, how urgent, who owns it, when it is due.
///
/// The status icon on the left is a button — one tap advances the task through
/// its workflow, because that is the single most common thing anyone does with
/// a task list, and making it cost a detail-screen visit is the difference
/// between a tool people use and one they abandon.
class TaskTile extends StatelessWidget {
  final TaskEntity task;
  final UserEntity? assignee;
  final VoidCallback? onTap;
  final VoidCallback? onAdvanceStatus;
  final bool isBusy;

  const TaskTile({
    super.key,
    required this.task,
    this.assignee,
    this.onTap,
    this.onAdvanceStatus,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final overdue = task.isOverdue();
    final statusPalette = StatusPalette.of(theme.brightness, task.status.tone);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.md),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusButton(
                task: task,
                isBusy: isBusy,
                onPressed: onAdvanceStatus,
                color: statusPalette.accent,
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        decoration: task.status.isComplete
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.status.isComplete
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Spacing.sm),
                    Wrap(
                      spacing: Spacing.sm,
                      runSpacing: Spacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill(
                          label: task.priority.label,
                          tone: task.priority.tone,
                          icon: task.priority.icon,
                          dense: true,
                        ),
                        StatusPill(
                          label: task.status.label,
                          tone: task.status.tone,
                          dense: true,
                        ),
                        if (task.dueDate != null)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                overdue
                                    ? Icons.event_busy_rounded
                                    : Icons.event_outlined,
                                size: 13,
                                color: overdue
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: Spacing.xs),
                              Text(
                                AppDateFormat.relativeDay(task.dueDate!),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: overdue
                                      ? theme.colorScheme.error
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Tooltip(
                message: assignee?.name ?? 'Unassigned',
                child: UserAvatar(user: assignee, size: 30),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  final TaskEntity task;
  final bool isBusy;
  final VoidCallback? onPressed;
  final Color color;

  const _StatusButton({
    required this.task,
    required this.isBusy,
    required this.color,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    if (isBusy) {
      return const SizedBox(
        height: 32,
        width: 32,
        child: Center(
          child: SizedBox(
            height: 18,
            width: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return IconButton(
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
      tooltip: onPressed == null
          ? task.status.label
          : 'Move to ${task.status.next.label}',
      icon: Icon(task.status.icon, color: color),
    );
  }
}
