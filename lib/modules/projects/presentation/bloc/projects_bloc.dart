import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/core/presentation/action_feedback.dart';
import 'package:task_flow/modules/organization/domain/entities/org_role.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class ProjectsEvent extends Equatable {
  const ProjectsEvent();

  @override
  List<Object?> get props => const [];
}

class ProjectsRequested extends ProjectsEvent {
  final String orgId;

  /// A pull-to-refresh keeps the current list on screen instead of flashing a
  /// skeleton over data the user is already reading.
  final bool isRefresh;

  const ProjectsRequested(this.orgId, {this.isRefresh = false});

  @override
  List<Object?> get props => [orgId, isRefresh];
}

class ProjectDeleteRequested extends ProjectsEvent {
  final String projectId;
  final String orgId;
  final OrgRole role;

  const ProjectDeleteRequested({
    required this.projectId,
    required this.orgId,
    required this.role,
  });

  @override
  List<Object?> get props => [projectId, orgId, role];
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class ProjectsState extends Equatable {
  const ProjectsState();

  /// Non-null on states that have something to draw, so the UI can keep showing
  /// the list while an action runs on top of it.
  ActionFeedback? get feedback => null;

  @override
  List<Object?> get props => const [];
}

class ProjectsInitial extends ProjectsState {
  const ProjectsInitial();
}

class ProjectsLoading extends ProjectsState {
  const ProjectsLoading();
}

class ProjectsSuccess extends ProjectsState {
  final List<ProjectEntity> projects;
  final bool isFromCache;
  final DateTime? cachedAt;

  /// The project currently being deleted — its row shows a spinner rather than
  /// the whole screen going blank.
  final String? busyProjectId;

  @override
  final ActionFeedback? feedback;

  const ProjectsSuccess(
    this.projects, {
    this.isFromCache = false,
    this.cachedAt,
    this.busyProjectId,
    this.feedback,
  });

  ProjectsSuccess copyWith({
    String? busyProjectId,
    ActionFeedback? feedback,
    bool clearBusy = false,
  }) =>
      ProjectsSuccess(
        projects,
        isFromCache: isFromCache,
        cachedAt: cachedAt,
        busyProjectId: clearBusy ? null : (busyProjectId ?? this.busyProjectId),
        feedback: feedback,
      );

  @override
  List<Object?> get props =>
      [projects, isFromCache, cachedAt, busyProjectId, feedback];
}

class ProjectsEmpty extends ProjectsState {
  final bool isFromCache;
  final DateTime? cachedAt;

  @override
  final ActionFeedback? feedback;

  const ProjectsEmpty({this.isFromCache = false, this.cachedAt, this.feedback});

  @override
  List<Object?> get props => [isFromCache, cachedAt, feedback];
}

class ProjectsFailure extends ProjectsState {
  final String message;
  final bool isOffline;

  const ProjectsFailure(this.message, {this.isOffline = false});

  @override
  List<Object?> get props => [message, isOffline];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

class ProjectsBloc extends Bloc<ProjectsEvent, ProjectsState> {
  final GetProjectsUseCase _getProjects;
  final DeleteProjectUseCase _deleteProject;
  final DataChangeBus _dataChanges;

  late final StreamSubscription<DataDomain> _changeSubscription;

  String _orgId = '';
  int _feedbackId = 0;

  ProjectsBloc(this._getProjects, this._deleteProject, this._dataChanges)
      : super(const ProjectsInitial()) {
    on<ProjectsRequested>(_onRequested);
    on<ProjectDeleteRequested>(_onDeleteRequested);

    // A project created or edited on another route lands here as a refresh.
    _changeSubscription =
        _dataChanges.onChangedIn(DataDomain.projects).listen((_) {
      if (_orgId.isNotEmpty) add(ProjectsRequested(_orgId, isRefresh: true));
    });
  }

  @override
  Future<void> close() {
    _changeSubscription.cancel();
    return super.close();
  }

  Future<void> _onRequested(
    ProjectsRequested event,
    Emitter<ProjectsState> emit,
  ) async {
    _orgId = event.orgId;
    if (!event.isRefresh) emit(const ProjectsLoading());
    await _load(event.orgId, emit);
  }

  Future<void> _onDeleteRequested(
    ProjectDeleteRequested event,
    Emitter<ProjectsState> emit,
  ) async {
    final current = state;
    if (current is ProjectsSuccess) {
      emit(current.copyWith(busyProjectId: event.projectId));
    }

    try {
      await _deleteProject(projectId: event.projectId, role: event.role);
      await _load(
        event.orgId,
        emit,
        feedback: _feedback('Project deleted'),
      );
    } catch (error) {
      // The list is still valid — say what went wrong and leave it alone.
      final message = ErrorPresenter.message(toApiException(error));
      if (current is ProjectsSuccess) {
        emit(current.copyWith(
          clearBusy: true,
          feedback: _feedback(message, isError: true),
        ));
      } else {
        emit(ProjectsFailure(message));
      }
    }
  }

  Future<void> _load(
    String orgId,
    Emitter<ProjectsState> emit, {
    ActionFeedback? feedback,
  }) async {
    try {
      final snapshot = await _getProjects(orgId);
      if (snapshot.data.isEmpty) {
        emit(ProjectsEmpty(
          isFromCache: snapshot.isFromCache,
          cachedAt: snapshot.cachedAt,
          feedback: feedback,
        ));
        return;
      }
      emit(ProjectsSuccess(
        snapshot.data,
        isFromCache: snapshot.isFromCache,
        cachedAt: snapshot.cachedAt,
        feedback: feedback,
      ));
    } catch (error) {
      final api = toApiException(error);
      emit(ProjectsFailure(
        ErrorPresenter.message(api),
        isOffline: ErrorPresenter.isOffline(api),
      ));
    }
  }

  ActionFeedback _feedback(String message, {bool isError = false}) =>
      ActionFeedback(id: ++_feedbackId, message: message, isError: isError);
}
