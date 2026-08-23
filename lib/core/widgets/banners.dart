import 'package:flutter/material.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// Sits under the app bar whenever the app is in simulated offline mode.
class OfflineBanner extends StatelessWidget {
  final VoidCallback? onRetry;

  const OfflineBanner({super.key, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusPalette.of(theme.brightness, StatusTone.warning);

    return Material(
      color: palette.tint,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Spacing.base,
          vertical: Spacing.sm,
        ),
        child: Row(
          children: [
            Icon(Icons.cloud_off_rounded, size: 16, color: palette.onTint),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Text(
                "You're offline — changes may not be saved",
                style: theme.textTheme.labelMedium?.copyWith(color: palette.onTint),
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: palette.onTint,
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Says plainly that what is on screen came from local storage, and when.
/// Without this, cached data is indistinguishable from live data — which is
/// how people end up acting on something an hour out of date.
class StaleDataNotice extends StatelessWidget {
  final DateTime? cachedAt;

  const StaleDataNotice({super.key, this.cachedAt});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = cachedAt == null
        ? 'from your last visit'
        : 'last updated ${AppDateFormat.timeAgo(cachedAt!).toLowerCase()}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.base,
        vertical: Spacing.sm,
      ),
      color: theme.colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          Icon(
            Icons.history_rounded,
            size: 15,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(
              'Showing saved data — $when',
              style: theme.textTheme.labelMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tells the user work is waiting to sync, with a count.
class PendingSyncNotice extends StatelessWidget {
  final int count;

  const PendingSyncNotice({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusPalette.of(theme.brightness, StatusTone.info);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.base,
        vertical: Spacing.sm,
      ),
      color: palette.tint,
      child: Row(
        children: [
          Icon(Icons.sync_rounded, size: 15, color: palette.onTint),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(
              '$count change${count == 1 ? '' : 's'} waiting to sync',
              style: theme.textTheme.labelMedium?.copyWith(color: palette.onTint),
            ),
          ),
        ],
      ),
    );
  }
}
