import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_summary.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class ProjectDetailEvent extends Equatable {
  const ProjectDetailEvent();

  @override
  List<Object?> get props => const [];
}

class ProjectDetailRequested extends ProjectDetailEvent {
  final String projectId;
  final String orgId;
  final bool isRefresh;

  const ProjectDetailRequested({
    required this.projectId,
    required this.orgId,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [projectId, orgId, isRefresh];
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class ProjectDetailState extends Equatable {
  const ProjectDetailState();

  @override
  List<Object?> get props => const [];
}

class ProjectDetailInitial extends ProjectDetailState {
  const ProjectDetailInitial();
}

class ProjectDetailLoading extends ProjectDetailState {
  const ProjectDetailLoading();
}

class ProjectDetailSuccess extends ProjectDetailState {
  final ProjectEntity project;
  final List<TaskEntity> tasks;
  final TaskSummary summary;
  final bool isFromCache;
  final DateTime? cachedAt;

  const ProjectDetailSuccess({
    required this.project,
    required this.tasks,
    required this.summary,
    this.isFromCache = false,
    this.cachedAt,
  });

  /// The project exists but has no tasks yet — a real state with its own copy,
  /// not an error and not an empty screen.
  bool get hasNoTasks => tasks.isEmpty;

  @override
  List<Object?> get props =>
      [project, tasks, summary, isFromCache, cachedAt];
}

class ProjectDetailFailure extends ProjectDetailState {
  final String message;
  final bool isOffline;

  const ProjectDetailFailure(this.message, {this.isOffline = false});

  @override
  List<Object?> get props => [message, isOffline];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

/// Loads a project and its tasks together, because the screen is meaningless
/// with only one of them, and derives the status summary from the tasks it just
/// fetched rather than asking for a second, disagreeing count.
class ProjectDetailBloc extends Bloc<ProjectDetailEvent, ProjectDetailState> {
  final GetProjectUseCase _getProject;
  final GetTasksUseCase _getTasks;
  final DataChangeBus _dataChanges;

  late final StreamSubscription<DataDomain> _changeSubscription;

  String _projectId = '';
  String _orgId = '';

  ProjectDetailBloc(this._getProject, this._getTasks, this._dataChanges)
      : super(const ProjectDetailInitial()) {
    on<ProjectDetailRequested>(_onRequested);

    _changeSubscription = _dataChanges.onChangedIn(DataDomain.tasks).listen((_) {
      if (_projectId.isEmpty) return;
      add(ProjectDetailRequested(
        projectId: _projectId,
        orgId: _orgId,
        isRefresh: true,
      ));
    });
  }

  @override
  Future<void> close() {
    _changeSubscription.cancel();
    return super.close();
  }

  Future<void> _onRequested(
    ProjectDetailRequested event,
    Emitter<ProjectDetailState> emit,
  ) async {
    _projectId = event.projectId;
    _orgId = event.orgId;
    if (!event.isRefresh) emit(const ProjectDetailLoading());
    try {
      final project = await _getProject(event.projectId);
      final tasks = await _getTasks(
        orgId: event.orgId,
        projectId: event.projectId,
      );
      emit(ProjectDetailSuccess(
        project: project.data,
        tasks: tasks.data,
        summary: TaskSummary.from(tasks.data),
        isFromCache: project.isFromCache || tasks.isFromCache,
        cachedAt: tasks.cachedAt ?? project.cachedAt,
      ));
    } catch (error) {
      final api = toApiException(error);
      emit(ProjectDetailFailure(
        ErrorPresenter.message(api),
        isOffline: ErrorPresenter.isOffline(api),
      ));
    }
  }
}
