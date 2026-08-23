import 'package:flutter/material.dart';
import 'package:task_flow/core/widgets/status_pill.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The result of the picker. A plain `String?` could not distinguish "cancelled"
/// from "unassign", and those mean very different things to the caller.
class AssigneeSelection {
  final String? userId;

  const AssigneeSelection(this.userId);

  bool get isUnassign => userId == null;
}

/// Picks an assignee from the current organization's members.
///
/// The list is already scoped to one org — but that is presentation, not
/// enforcement: `AssignTaskUseCase` re-checks membership, and the backend checks
/// it again. This sheet is the convenient path, not the only gate.
class AssigneePickerSheet extends StatelessWidget {
  final List<OrgMemberEntity> members;
  final String? selectedUserId;

  const AssigneePickerSheet({
    super.key,
    required this.members,
    this.selectedUserId,
  });

  static Future<AssigneeSelection?> show(
    BuildContext context, {
    required List<OrgMemberEntity> members,
    String? selectedUserId,
  }) =>
      showModalBottomSheet<AssigneeSelection>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => AssigneePickerSheet(
          members: members,
          selectedUserId: selectedUserId,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.base,
                0,
                Spacing.base,
                Spacing.sm,
              ),
              child: Text('Assign to', style: theme.textTheme.titleLarge),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    leading: const UserAvatar(user: null, size: 36),
                    title: const Text('Unassigned'),
                    subtitle: const Text('Leave this task without an owner'),
                    trailing: selectedUserId == null
                        ? Icon(Icons.check_rounded,
                            color: theme.colorScheme.primary)
                        : null,
                    onTap: () => Navigator.of(context)
                        .pop(const AssigneeSelection(null)),
                  ),
                  const Divider(),
                  for (final member in members)
                    ListTile(
                      leading: UserAvatar(user: member.user, size: 36),
                      title: Text(member.user.name),
                      subtitle: Text(member.user.email),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (member.role.isAdmin)
                            StatusPill(
                              label: member.role.label,
                              tone: StatusTone.info,
                              dense: true,
                            ),
                          if (selectedUserId == member.user.id)
                            Padding(
                              padding: const EdgeInsets.only(left: Spacing.sm),
                              child: Icon(
                                Icons.check_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                        ],
                      ),
                      onTap: () => Navigator.of(context)
                          .pop(AssigneeSelection(member.user.id)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.sm),
          ],
        ),
      ),
    );
  }
}
