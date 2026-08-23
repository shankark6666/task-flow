import 'package:flutter/material.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_filter.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The full filter surface: status, priority, assignee and a due-date range.
///
/// It edits a local copy and only hands back a filter when the user applies it,
/// so half-built criteria never reach the list — and "Clear all" is always one
/// tap away, which is what stops people getting stranded on an empty screen.
class TaskFilterSheet extends StatefulWidget {
  final TaskFilter filter;
  final List<OrgMemberEntity> members;

  const TaskFilterSheet({
    super.key,
    required this.filter,
    required this.members,
  });

  static Future<TaskFilter?> show(
    BuildContext context, {
    required TaskFilter filter,
    required List<OrgMemberEntity> members,
  }) =>
      showModalBottomSheet<TaskFilter>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => TaskFilterSheet(filter: filter, members: members),
      );

  @override
  State<TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<TaskFilterSheet> {
  late TaskFilter _draft = widget.filter;

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _draft.dueFrom != null && _draft.dueTo != null
          ? DateTimeRange(start: _draft.dueFrom!, end: _draft.dueTo!)
          : null,
    );
    if (range == null) return;
    setState(() {
      _draft = _draft.copyWith(dueFrom: range.start, dueTo: range.end);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.base,
                0,
                Spacing.base,
                Spacing.sm,
              ),
              child: Row(
                children: [
                  Text('Filters', style: theme.textTheme.titleLarge),
                  const Spacer(),
                  TextButton(
                    onPressed: _draft.isActive
                        ? () => setState(() => _draft = TaskFilter.empty)
                        : null,
                    child: const Text('Clear all'),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: Spacing.base),
                children: [
                  _SectionLabel('Status'),
                  Wrap(
                    spacing: Spacing.sm,
                    children: [
                      for (final status in TaskStatus.values)
                        FilterChip(
                          label: Text(status.label),
                          selected: _draft.statuses.contains(status),
                          onSelected: (selected) => setState(() {
                            final next = {..._draft.statuses};
                            if (selected) {
                              next.add(status);
                            } else {
                              next.remove(status);
                            }
                            _draft = _draft.copyWith(statuses: next);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacing.base),
                  _SectionLabel('Priority'),
                  Wrap(
                    spacing: Spacing.sm,
                    children: [
                      for (final priority in TaskPriority.values)
                        FilterChip(
                          label: Text(priority.label),
                          selected: _draft.priorities.contains(priority),
                          onSelected: (selected) => setState(() {
                            final next = {..._draft.priorities};
                            if (selected) {
                              next.add(priority);
                            } else {
                              next.remove(priority);
                            }
                            _draft = _draft.copyWith(priorities: next);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacing.base),
                  _SectionLabel('Assignee'),
                  Wrap(
                    spacing: Spacing.sm,
                    runSpacing: Spacing.xs,
                    children: [
                      FilterChip(
                        avatar: const Icon(Icons.person_off_outlined, size: 16),
                        label: const Text('Unassigned'),
                        selected: _draft.includeUnassigned,
                        onSelected: (selected) => setState(() {
                          _draft = _draft.copyWith(includeUnassigned: selected);
                        }),
                      ),
                      for (final member in widget.members)
                        FilterChip(
                          avatar: UserAvatar(user: member.user, size: 22),
                          label: Text(member.user.name),
                          selected: _draft.assigneeIds.contains(member.user.id),
                          onSelected: (selected) => setState(() {
                            final next = {..._draft.assigneeIds};
                            if (selected) {
                              next.add(member.user.id);
                            } else {
                              next.remove(member.user.id);
                            }
                            _draft = _draft.copyWith(assigneeIds: next);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacing.base),
                  _SectionLabel('Due date'),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDateRange,
                          icon: const Icon(Icons.date_range_rounded, size: 18),
                          label: Text(
                            _draft.dueFrom == null || _draft.dueTo == null
                                ? 'Any date'
                                : '${AppDateFormat.short(_draft.dueFrom!)} – '
                                    '${AppDateFormat.short(_draft.dueTo!)}',
                          ),
                        ),
                      ),
                      if (_draft.dueFrom != null || _draft.dueTo != null)
                        IconButton(
                          tooltip: 'Clear dates',
                          onPressed: () => setState(() {
                            _draft = _draft.copyWith(
                              clearDueFrom: true,
                              clearDueTo: true,
                            );
                          }),
                          icon: const Icon(Icons.clear_rounded),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacing.lg),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Spacing.base),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_draft),
                  child: const Text('Apply filters'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.sm),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );
}
