import 'package:flutter/material.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_summary.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_visuals.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The per-status counts, as tappable tiles that filter the list below them.
class TaskSummaryRow extends StatelessWidget {
  final TaskSummary summary;
  final TaskStatus? selected;
  final ValueChanged<TaskStatus?>? onSelect;

  const TaskSummaryRow({
    super.key,
    required this.summary,
    this.selected,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.base),
      child: Row(
        children: [
          for (final status in TaskStatus.values) ...[
            _SummaryTile(
              label: status.label,
              count: summary.of(status),
              tone: status.tone,
              isSelected: selected == status,
              onTap: onSelect == null
                  ? null
                  : () => onSelect!(selected == status ? null : status),
            ),
            const SizedBox(width: Spacing.sm),
          ],
          if (summary.overdueCount > 0)
            _SummaryTile(
              label: 'Overdue',
              count: summary.overdueCount,
              tone: StatusTone.danger,
              isSelected: false,
            ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final int count;
  final StatusTone tone;
  final bool isSelected;
  final VoidCallback? onTap;

  const _SummaryTile({
    required this.label,
    required this.count,
    required this.tone,
    required this.isSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusPalette.of(theme.brightness, tone);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Radii.md),
      child: Container(
        width: 104,
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md,
          vertical: Spacing.md,
        ),
        decoration: BoxDecoration(
          color: palette.tint,
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(
            color: isSelected ? palette.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(color: palette.onTint),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: palette.onTint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
