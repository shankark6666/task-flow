import 'package:flutter/material.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// A small tinted label — task status, priority, role, project status.
///
/// One component for all of them so weight, radius and padding never drift, and
/// so colour always comes from the status family rather than the accent.
class StatusPill extends StatelessWidget {
  final String label;
  final StatusTone tone;
  final IconData? icon;
  final bool dense;

  const StatusPill({
    super.key,
    required this.label,
    required this.tone,
    this.icon,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusPalette.of(theme.brightness, tone);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? Spacing.sm : Spacing.md,
        vertical: dense ? 2 : Spacing.xs,
      ),
      decoration: BoxDecoration(
        color: palette.tint,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 12 : 14, color: palette.onTint),
            const SizedBox(width: Spacing.xs),
          ],
          Text(
            label,
            style: (dense
                    ? theme.textTheme.labelSmall
                    : theme.textTheme.labelMedium)
                ?.copyWith(color: palette.onTint),
          ),
        ],
      ),
    );
  }
}

/// A dot + label, for places where a filled pill would be too loud — inside a
/// dense row that already has one.
class StatusDot extends StatelessWidget {
  final String label;
  final StatusTone tone;

  const StatusDot({super.key, required this.label, required this.tone});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusPalette.of(theme.brightness, tone);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 8,
          width: 8,
          decoration: BoxDecoration(color: palette.accent, shape: BoxShape.circle),
        ),
        const SizedBox(width: Spacing.sm),
        Text(
          label,
          style: theme.textTheme.labelMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
