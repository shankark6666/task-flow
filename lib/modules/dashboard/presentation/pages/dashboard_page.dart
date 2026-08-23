import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/core/widgets/status_pill.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:task_flow/modules/organization/presentation/bloc/members_cubit.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_tile.dart';
import 'package:task_flow/theme/app_colors.dart';
import 'package:task_flow/theme/app_theme.dart';

/// The landing screen: what is assigned to me, and how the organization is
/// doing overall. Composed from the projects and tasks use cases, so its
/// numbers cannot disagree with the screens they came from.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => sl<DashboardBloc>()
                ..add(DashboardRequested(
                  orgId: session.orgId,
                  userId: session.userId,
                )),
            ),
            BlocProvider(create: (_) => sl<MembersCubit>()..load(session.orgId)),
          ],
          child: _DashboardView(session: session),
        ),
      );
}

class _DashboardView extends StatelessWidget {
  final AuthSession session;

  const _DashboardView({required this.session});

  Future<void> _refresh(BuildContext context) async {
    context.read<DashboardBloc>().add(DashboardRequested(
          orgId: session.orgId,
          userId: session.userId,
          isRefresh: true,
        ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final members = context.watch<MembersCubit>().state;

    return AppShell(
      title: 'Hello, ${session.user.name.split(' ').first}',
      destination: AppDestination.dashboard,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: Spacing.base),
          child: Center(child: UserAvatar(user: session.user, size: 32)),
        ),
      ],
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) => switch (state) {
          DashboardInitial() || DashboardLoading() => const ListLoadingView(),
          DashboardFailure(:final message, :final isOffline) =>
            RefreshableMessage(
              onRefresh: () => _refresh(context),
              child: ErrorView(
                message: message,
                isOffline: isOffline,
                onRetry: () => _refresh(context),
              ),
            ),
          DashboardEmpty() => RefreshableMessage(
              onRefresh: () => _refresh(context),
              child: EmptyView(
                icon: Icons.rocket_launch_outlined,
                title: 'Nothing here yet',
                message:
                    'Create a project to give ${session.organization.name} '
                    'somewhere to put its work.',
                actionLabel: 'Create project',
                onAction: () =>
                    sl<AppState>().goTo(AppLink.toProjectForm(projectId: '')),
              ),
            ),
          DashboardSuccess() => Column(
              children: [
                if (state.isFromCache) StaleDataNotice(cachedAt: state.cachedAt),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => _refresh(context),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(Spacing.base),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: 'Assigned to me',
                                value: '${state.mySummary.total}',
                                caption:
                                    '${state.mySummary.completed} completed',
                                tone: StatusTone.info,
                                icon: Icons.assignment_ind_outlined,
                              ),
                            ),
                            const SizedBox(width: Spacing.md),
                            Expanded(
                              child: _StatCard(
                                label: 'Overdue',
                                value: '${state.orgSummary.overdueCount}',
                                caption: 'across the org',
                                tone: state.orgSummary.overdueCount > 0
                                    ? StatusTone.danger
                                    : StatusTone.success,
                                icon: Icons.event_busy_outlined,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _StatCard(
                                label: 'Projects',
                                value: '${state.projects.length}',
                                caption: session.organization.name,
                                tone: StatusTone.neutral,
                                icon: Icons.folder_outlined,
                                onTap: () =>
                                    sl<AppState>().goTo(AppLink.toProjects()),
                              ),
                            ),
                            const SizedBox(width: Spacing.md),
                            Expanded(
                              child: _StatCard(
                                label: 'Open tasks',
                                value: '${state.orgSummary.total - state.orgSummary.completed}',
                                caption: '${state.orgSummary.total} in total',
                                tone: StatusTone.warning,
                                icon: Icons.checklist_rounded,
                                onTap: () => sl<AppState>()
                                    .goTo(AppLink.toTasks(projectId: '')),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.lg),
                        Row(
                          children: [
                            Text('Your focus', style: theme.textTheme.titleMedium),
                            const SizedBox(width: Spacing.sm),
                            StatusPill(
                              label: '${state.focusTasks.length}',
                              tone: StatusTone.neutral,
                              dense: true,
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => sl<AppState>()
                                  .goTo(AppLink.toTasks(projectId: '')),
                              child: const Text('See all'),
                            ),
                          ],
                        ),
                        const SizedBox(height: Spacing.sm),
                        if (state.focusTasks.isEmpty)
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(Spacing.lg),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.celebration_outlined,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: Spacing.md),
                                  Expanded(
                                    child: Text(
                                      'Nothing open is assigned to you. '
                                      'Pick something up from the task list.',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          for (final TaskEntity task in state.focusTasks)
                            Padding(
                              padding: const EdgeInsets.only(bottom: Spacing.md),
                              child: TaskTile(
                                task: task,
                                assignee: members.userFor(task.assigneeId),
                                onTap: () => sl<AppState>()
                                    .goTo(AppLink.toTaskDetail(taskId: task.id)),
                              ),
                            ),
                        const SizedBox(height: Spacing.lg),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final StatusTone tone;
  final IconData icon;
  final VoidCallback? onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.tone,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StatusPalette.of(theme.brightness, tone);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.md),
        child: Padding(
          padding: const EdgeInsets.all(Spacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(Spacing.sm),
                    decoration: BoxDecoration(
                      color: palette.tint,
                      borderRadius: BorderRadius.circular(Radii.sm),
                    ),
                    child: Icon(icon, size: 16, color: palette.onTint),
                  ),
                  const Spacer(),
                  if (onTap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: Spacing.md),
              Text(value, style: theme.textTheme.headlineMedium),
              Text(label, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                caption,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
