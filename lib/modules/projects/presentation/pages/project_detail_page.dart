import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/organization/presentation/bloc/members_cubit.dart';
import 'package:task_flow/modules/projects/presentation/bloc/project_detail_bloc.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_summary_row.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_tile.dart';
import 'package:task_flow/theme/app_theme.dart';

/// A project, its status breakdown, and the tasks inside it.
class ProjectDetailPage extends StatelessWidget {
  final String projectId;

  const ProjectDetailPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => sl<ProjectDetailBloc>()
                ..add(ProjectDetailRequested(
                  projectId: projectId,
                  orgId: session.orgId,
                )),
            ),
            BlocProvider(create: (_) => sl<MembersCubit>()..load(session.orgId)),
          ],
          child: _ProjectDetailView(projectId: projectId, session: session),
        ),
      );
}

class _ProjectDetailView extends StatefulWidget {
  final String projectId;
  final AuthSession session;

  const _ProjectDetailView({required this.projectId, required this.session});

  @override
  State<_ProjectDetailView> createState() => _ProjectDetailViewState();
}

class _ProjectDetailViewState extends State<_ProjectDetailView> {
  TaskStatus? _statusFilter;

  Future<void> _refresh() async {
    context.read<ProjectDetailBloc>().add(ProjectDetailRequested(
          projectId: widget.projectId,
          orgId: widget.session.orgId,
          isRefresh: true,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProjectDetailBloc, ProjectDetailState>(
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              switch (state) {
                ProjectDetailSuccess(:final project) => project.name,
                _ => 'Project',
              },
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => sl<AppState>().pop(),
            ),
            actions: [
              if (state is ProjectDetailSuccess)
                IconButton(
                  tooltip: 'Edit project',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => sl<AppState>()
                      .goTo(AppLink.toProjectForm(projectId: widget.projectId)),
                ),
            ],
          ),
          floatingActionButton: state is ProjectDetailSuccess
              ? FloatingActionButton.extended(
                  onPressed: () => sl<AppState>().goTo(
                    AppLink.toTaskForm(projectId: widget.projectId, taskId: ''),
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New task'),
                )
              : null,
          body: switch (state) {
            ProjectDetailInitial() ||
            ProjectDetailLoading() =>
              const ListLoadingView(),
            ProjectDetailFailure(:final message, :final isOffline) =>
              RefreshableMessage(
                onRefresh: _refresh,
                child: ErrorView(
                  message: message,
                  isOffline: isOffline,
                  onRetry: _refresh,
                ),
              ),
            ProjectDetailSuccess() => _content(context, state),
          },
        );
      },
    );
  }

  Widget _content(BuildContext context, ProjectDetailSuccess state) {
    final theme = Theme.of(context);
    final members = context.watch<MembersCubit>().state;
    final tasks = _statusFilter == null
        ? state.tasks
        : state.tasks.where((task) => task.status == _statusFilter).toList();

    return Column(
      children: [
        if (state.isFromCache) StaleDataNotice(cachedAt: state.cachedAt),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.only(bottom: Spacing.xxl + Spacing.lg),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.all(Spacing.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.project.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: Spacing.md),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: Spacing.xs),
                          Text(
                            'Created ${AppDateFormat.full(state.project.createdAt)}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${(state.summary.completionRatio * 100).round()}% complete',
                            style: theme.textTheme.labelMedium,
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(Radii.pill),
                        child: LinearProgressIndicator(
                          value: state.summary.completionRatio,
                          minHeight: 6,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                    ],
                  ),
                ),
                TaskSummaryRow(
                  summary: state.summary,
                  selected: _statusFilter,
                  onSelect: (status) => setState(() => _statusFilter = status),
                ),
                const SizedBox(height: Spacing.lg),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.base),
                  child: Row(
                    children: [
                      Text('Tasks', style: theme.textTheme.titleMedium),
                      const SizedBox(width: Spacing.sm),
                      Text(
                        '${tasks.length}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => sl<AppState>().goTo(
                          AppLink.toTasks(projectId: widget.projectId),
                        ),
                        child: const Text('Filter & sort'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                if (tasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Spacing.xl),
                    child: EmptyView(
                      icon: Icons.checklist_rounded,
                      title: _statusFilter == null
                          ? 'No tasks in this project'
                          : 'Nothing is ${_statusFilter!.label.toLowerCase()}',
                      message: _statusFilter == null
                          ? 'Add the first task to get this project moving.'
                          : 'Pick another status above to see other work.',
                      actionLabel: _statusFilter == null ? 'Add task' : null,
                      onAction: _statusFilter == null
                          ? () => sl<AppState>().goTo(AppLink.toTaskForm(
                                projectId: widget.projectId,
                                taskId: '',
                              ))
                          : null,
                    ),
                  )
                else
                  for (final task in tasks)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        Spacing.base,
                        0,
                        Spacing.base,
                        Spacing.md,
                      ),
                      child: TaskTile(
                        task: task,
                        assignee: members.userFor(task.assigneeId),
                        onTap: () => sl<AppState>()
                            .goTo(AppLink.toTaskDetail(taskId: task.id)),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
