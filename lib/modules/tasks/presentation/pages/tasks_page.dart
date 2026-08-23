import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/organization/presentation/bloc/members_cubit.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_filter.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_filter_sheet.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/task_tile.dart';
import 'package:task_flow/theme/app_theme.dart';

/// Every task in the organization, or one project's worth when [projectId] is
/// set. The same screen serves both because the difference is a query, not a
/// different way of working with a list.
class TasksPage extends StatelessWidget {
  final String projectId;

  const TasksPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => sl<TasksBloc>()
                ..add(TasksRequested(
                  orgId: session.orgId,
                  projectId: projectId,
                )),
            ),
            BlocProvider(create: (_) => sl<MembersCubit>()..load(session.orgId)),
          ],
          child: _TasksView(projectId: projectId, session: session),
        ),
      );
}

class _TasksView extends StatefulWidget {
  final String projectId;
  final AuthSession session;

  const _TasksView({required this.projectId, required this.session});

  @override
  State<_TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<_TasksView> {
  final _searchController = TextEditingController();

  bool get _isProjectScoped => widget.projectId.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    context.read<TasksBloc>().add(TasksRequested(
          orgId: widget.session.orgId,
          projectId: widget.projectId,
          isRefresh: true,
        ));
  }

  Future<void> _openFilters(TaskFilter current) async {
    final bloc = context.read<TasksBloc>();
    final members = context.read<MembersCubit>().state.members;
    final updated = await TaskFilterSheet.show(
      context,
      filter: current,
      members: members,
    );
    if (updated == null) return;
    _searchController.text = updated.query;
    bloc.add(TasksFilterChanged(updated));
  }

  @override
  Widget build(BuildContext context) {
    final members = context.watch<MembersCubit>().state;

    return AppShell(
      title: _isProjectScoped ? 'Project tasks' : 'All tasks',
      destination: _isProjectScoped ? null : AppDestination.tasks,
      leading: _isProjectScoped
          ? IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => sl<AppState>().pop(),
            )
          : null,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => sl<AppState>().goTo(
          AppLink.toTaskForm(projectId: widget.projectId, taskId: ''),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New task'),
      ),
      body: BlocConsumer<TasksBloc, TasksState>(
        listenWhen: (previous, current) =>
            current.feedback != null && previous.feedback != current.feedback,
        listener: (context, state) => showAppSnackBar(
          context,
          state.feedback!.message,
          isError: state.feedback!.isError,
        ),
        builder: (context, state) {
          final filter = state.filter;

          return Column(
            children: [
              _FilterBar(
                controller: _searchController,
                filter: filter,
                onQueryChanged: (query) => context
                    .read<TasksBloc>()
                    .add(TasksFilterChanged(filter.copyWith(query: query))),
                onOpenFilters: () => _openFilters(filter),
                onClear: () {
                  _searchController.clear();
                  context
                      .read<TasksBloc>()
                      .add(const TasksFilterChanged(TaskFilter.empty));
                },
              ),
              Expanded(
                child: switch (state) {
                  TasksInitial() || TasksLoading() => const ListLoadingView(),
                  TasksFailure(:final message, :final isOffline) =>
                    RefreshableMessage(
                      onRefresh: _refresh,
                      child: ErrorView(
                        message: message,
                        isOffline: isOffline,
                        onRetry: _refresh,
                      ),
                    ),
                  TasksEmpty(:final isFilteredOut, :final isFromCache, :final cachedAt) =>
                    Column(
                      children: [
                        if (isFromCache) StaleDataNotice(cachedAt: cachedAt),
                        Expanded(
                          child: RefreshableMessage(
                            onRefresh: _refresh,
                            child: isFilteredOut
                                ? EmptyView(
                                    icon: Icons.filter_alt_off_outlined,
                                    title: 'No tasks match these filters',
                                    message:
                                        'Try widening the search, or clear the '
                                        'filters to see everything again.',
                                    actionLabel: 'Clear filters',
                                    onAction: () {
                                      _searchController.clear();
                                      context.read<TasksBloc>().add(
                                            const TasksFilterChanged(
                                              TaskFilter.empty,
                                            ),
                                          );
                                    },
                                  )
                                : EmptyView(
                                    icon: Icons.checklist_rounded,
                                    title: 'No tasks yet',
                                    message:
                                        'Create a task and assign it to someone '
                                        'on the team.',
                                    actionLabel: 'Create task',
                                    onAction: () => sl<AppState>().goTo(
                                      AppLink.toTaskForm(
                                        projectId: widget.projectId,
                                        taskId: '',
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  TasksSuccess(
                    :final visibleTasks,
                    :final allTasks,
                    :final isFromCache,
                    :final cachedAt,
                    :final busyTaskId,
                  ) =>
                    Column(
                      children: [
                        if (isFromCache) StaleDataNotice(cachedAt: cachedAt),
                        if (filter.isActive)
                          _ResultCount(
                            visible: visibleTasks.length,
                            total: allTasks.length,
                          ),
                        Expanded(
                          child: RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(
                                Spacing.base,
                                Spacing.base,
                                Spacing.base,
                                Spacing.xxl + Spacing.lg,
                              ),
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: visibleTasks.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: Spacing.md),
                              itemBuilder: (context, index) {
                                final task = visibleTasks[index];
                                return TaskTile(
                                  task: task,
                                  assignee: members.userFor(task.assigneeId),
                                  isBusy: busyTaskId == task.id,
                                  onTap: () => sl<AppState>().goTo(
                                    AppLink.toTaskDetail(taskId: task.id),
                                  ),
                                  onAdvanceStatus: () =>
                                      context.read<TasksBloc>().add(
                                            TaskStatusUpdated(
                                              taskId: task.id,
                                              status: task.status.next,
                                            ),
                                          ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final TextEditingController controller;
  final TaskFilter filter;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onOpenFilters;
  final VoidCallback onClear;

  const _FilterBar({
    required this.controller,
    required this.filter,
    required this.onQueryChanged,
    required this.onOpenFilters,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeCount = filter.activeCriteriaCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.base,
        Spacing.md,
        Spacing.base,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onQueryChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search tasks',
                isDense: true,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: filter.query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          controller.clear();
                          onQueryChanged('');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Badge(
            isLabelVisible: activeCount > 0,
            label: Text('$activeCount'),
            child: IconButton.filledTonal(
              tooltip: 'Filters',
              onPressed: onOpenFilters,
              icon: const Icon(Icons.tune_rounded),
            ),
          ),
          if (filter.isActive)
            IconButton(
              tooltip: 'Clear filters',
              onPressed: onClear,
              icon: Icon(
                Icons.filter_alt_off_outlined,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultCount extends StatelessWidget {
  final int visible;
  final int total;

  const _ResultCount({required this.visible, required this.total});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.base,
        Spacing.md,
        Spacing.base,
        0,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Showing $visible of $total tasks',
          style: theme.textTheme.labelMedium
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
