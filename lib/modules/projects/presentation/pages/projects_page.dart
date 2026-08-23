import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_router.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/presentation/action_feedback.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/core/widgets/banners.dart';
import 'package:task_flow/core/widgets/confirm_dialog.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/presentation/bloc/projects_bloc.dart';
import 'package:task_flow/modules/projects/presentation/widgets/project_card.dart';
import 'package:task_flow/theme/app_theme.dart';

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => BlocProvider(
          create: (_) =>
              sl<ProjectsBloc>()..add(ProjectsRequested(session.orgId)),
          child: _ProjectsView(session: session),
        ),
      );
}

class _ProjectsView extends StatelessWidget {
  final AuthSession session;

  const _ProjectsView({required this.session});

  Future<void> _refresh(BuildContext context) async {
    context
        .read<ProjectsBloc>()
        .add(ProjectsRequested(session.orgId, isRefresh: true));
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProjectEntity project,
  ) async {
    final bloc = context.read<ProjectsBloc>();
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete "${project.name}"?',
      message:
          'This removes the project and all ${project.taskCount} of its tasks. '
          'This cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;
    bloc.add(ProjectDeleteRequested(
      projectId: project.id,
      orgId: session.orgId,
      role: session.role,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: session.organization.name,
      destination: AppDestination.projects,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            sl<AppState>().goTo(AppLink.toProjectForm(projectId: '')),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New project'),
      ),
      body: BlocConsumer<ProjectsBloc, ProjectsState>(
        listenWhen: (previous, current) =>
            current.feedback != null && previous.feedback != current.feedback,
        listener: (context, state) {
          final ActionFeedback feedback = state.feedback!;
          showAppSnackBar(context, feedback.message, isError: feedback.isError);
        },
        builder: (context, state) => switch (state) {
          ProjectsInitial() || ProjectsLoading() => const ListLoadingView(),
          ProjectsFailure(:final message, :final isOffline) => RefreshableMessage(
              onRefresh: () => _refresh(context),
              child: ErrorView(
                message: message,
                isOffline: isOffline,
                onRetry: () => _refresh(context),
              ),
            ),
          ProjectsEmpty() => RefreshableMessage(
              onRefresh: () => _refresh(context),
              child: EmptyView(
                icon: Icons.folder_open_rounded,
                title: 'No projects yet',
                message:
                    'Create the first project for ${session.organization.name} '
                    'and start adding work to it.',
                actionLabel: 'Create project',
                onAction: () =>
                    sl<AppState>().goTo(AppLink.toProjectForm(projectId: '')),
              ),
            ),
          ProjectsSuccess(
            :final projects,
            :final isFromCache,
            :final cachedAt,
            :final busyProjectId,
          ) =>
            Column(
              children: [
                if (isFromCache) StaleDataNotice(cachedAt: cachedAt),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => _refresh(context),
                    child: _ProjectsList(
                      projects: projects,
                      busyProjectId: busyProjectId,
                      canDelete: session.role.canDeleteProject,
                      onOpen: (project) => sl<AppState>()
                          .goTo(AppLink.toProjectDetail(projectId: project.id)),
                      onEdit: (project) => sl<AppState>()
                          .goTo(AppLink.toProjectForm(projectId: project.id)),
                      onDelete: (project) => _confirmDelete(context, project),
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

/// One column on a phone, two on a tablet — same card, different constraints.
class _ProjectsList extends StatelessWidget {
  final List<ProjectEntity> projects;
  final String? busyProjectId;
  final bool canDelete;
  final ValueChanged<ProjectEntity> onOpen;
  final ValueChanged<ProjectEntity> onEdit;
  final ValueChanged<ProjectEntity> onDelete;

  const _ProjectsList({
    required this.projects,
    required this.busyProjectId,
    required this.canDelete,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final columns = Breakpoints.isTablet(context) ? 2 : 1;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(
        Spacing.base,
        Spacing.base,
        Spacing.base,
        Spacing.xxl + Spacing.lg,
      ),
      physics: const AlwaysScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: Spacing.md,
        crossAxisSpacing: Spacing.md,
        // Tall enough for two lines of description plus a row of pills that
        // may itself wrap on a narrow tablet column.
        mainAxisExtent: 196,
      ),
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final project = projects[index];
        return ProjectCard(
          project: project,
          canDelete: canDelete,
          isBusy: busyProjectId == project.id,
          onTap: () => onOpen(project),
          onEdit: () => onEdit(project),
          onDelete: () => onDelete(project),
        );
      },
    );
  }
}
