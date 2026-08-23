import 'package:flutter/material.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The confirmation every destructive action goes through.
///
/// Centralised so the wording, the button order and the destructive styling are
/// the same each time — a delete dialog that looks different from the last one
/// is a delete dialog people stop reading.
class ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDestructive;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'Confirm',
    this.cancelLabel = 'Cancel',
    this.isDestructive = false,
  });

  /// Material's dialog transition (250ms) plus a frame of slack.
  ///
  /// The route is only really gone once that animation finishes; acting sooner
  /// means changing the page stack underneath a route that is still on top.
  static const _exitDuration = Duration(milliseconds: 300);

  /// Resolves true only when the user explicitly confirms; dismissing counts
  /// as "no".
  ///
  /// It waits out the dialog's exit before returning. The caller usually acts
  /// on the answer immediately, and some of those actions — signing out —
  /// replace the whole page stack. Doing that while a dialog is still animating
  /// off the Navigator trips assertions inside the framework, because the route
  /// being dismissed is still the top one.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDestructive: isDestructive,
      ),
    );
    await Future<void>.delayed(_exitDuration);
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
      ),
      title: Text(title, style: theme.textTheme.titleLarge),
      content: Text(message, style: theme.textTheme.bodyMedium),
      actionsPadding: const EdgeInsets.fromLTRB(
        Spacing.base,
        0,
        Spacing.base,
        Spacing.base,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: isDestructive
              ? FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                  minimumSize: const Size(0, 44),
                )
              : FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
