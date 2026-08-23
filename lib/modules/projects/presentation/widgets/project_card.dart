import 'package:flutter/material.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/widgets/status_pill.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

class ProjectCard extends StatelessWidget {
  final ProjectEntity project;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// Only an org admin gets the delete option. The rule is also enforced in the
  /// use case and again by the backend — this just avoids offering an action
  /// that would be refused.
  final bool canDelete;
  final bool isBusy;

  const ProjectCard({
    super.key,
    required this.project,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.canDelete = false,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: InkWell(
        onTap: isBusy ? null : onTap,
        borderRadius: BorderRadius.circular(Radii.md),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      project.name,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isBusy)
                    const Padding(
                      padding: EdgeInsets.only(left: Spacing.sm),
                      child: SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (onEdit != null || onDelete != null)
                    _ProjectMenu(
                      onEdit: onEdit,
                      onDelete: canDelete ? onDelete : null,
                    ),
                ],
              ),
              const SizedBox(height: Spacing.xs),
              Text(
                project.description,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: Spacing.md),
              // The pills wrap rather than overflow: in a two-column grid on a
              // tablet a card is under 300px wide, which is not enough for
              // both pills and a date on one line.
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: Spacing.sm,
                      runSpacing: Spacing.xs,
                      children: [
                        StatusPill(
                          label: '${project.taskCount} '
                              '${project.taskCount == 1 ? 'task' : 'tasks'}',
                          tone: StatusTone.info,
                          icon: Icons.checklist_rounded,
                          dense: true,
                        ),
                        StatusPill(
                          label: project.status.label,
                          tone: project.status == ProjectStatus.active
                              ? StatusTone.success
                              : StatusTone.neutral,
                          dense: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Text(
                    AppDateFormat.short(project.createdAt),
                    style: theme.textTheme.labelMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectMenu extends StatelessWidget {
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _ProjectMenu({this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Project actions',
      icon: const Icon(Icons.more_vert_rounded, size: 20),
      padding: EdgeInsets.zero,
      onSelected: (value) => switch (value) {
        'edit' => onEdit?.call(),
        'delete' => onDelete?.call(),
        _ => null,
      },
      itemBuilder: (context) => [
        if (onEdit != null)
          const PopupMenuItem(
            value: 'edit',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.edit_outlined, size: 20),
              title: Text('Edit project'),
            ),
          ),
        if (onDelete != null)
          PopupMenuItem(
            value: 'delete',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                'Delete project',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
      ],
    );
  }
}
