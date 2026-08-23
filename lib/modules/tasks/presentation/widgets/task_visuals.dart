import 'package:flutter/material.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';

/// How the domain enums look.
///
/// Deliberately outside the entities: `TaskStatus` should not know what an
/// `IconData` is. Every screen imports these, so a status is the same colour
/// on the list, the detail page and the dashboard.
extension TaskStatusVisuals on TaskStatus {
  StatusTone get tone => switch (this) {
        TaskStatus.todo => StatusTone.neutral,
        TaskStatus.inProgress => StatusTone.info,
        TaskStatus.review => StatusTone.warning,
        TaskStatus.done => StatusTone.success,
      };

  IconData get icon => switch (this) {
        TaskStatus.todo => Icons.radio_button_unchecked_rounded,
        TaskStatus.inProgress => Icons.timelapse_rounded,
        TaskStatus.review => Icons.rate_review_outlined,
        TaskStatus.done => Icons.check_circle_rounded,
      };
}

extension TaskPriorityVisuals on TaskPriority {
  StatusTone get tone => switch (this) {
        TaskPriority.low => StatusTone.neutral,
        TaskPriority.medium => StatusTone.info,
        TaskPriority.high => StatusTone.warning,
        TaskPriority.urgent => StatusTone.danger,
      };

  IconData get icon => switch (this) {
        TaskPriority.low => Icons.arrow_downward_rounded,
        TaskPriority.medium => Icons.remove_rounded,
        TaskPriority.high => Icons.arrow_upward_rounded,
        TaskPriority.urgent => Icons.priority_high_rounded,
      };
}
