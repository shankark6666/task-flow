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

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => const [];
}

class DashboardRequested extends DashboardEvent {
  final String orgId;
  final String userId;
  final bool isRefresh;

  const DashboardRequested({
    required this.orgId,
    required this.userId,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [orgId, userId, isRefresh];
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => const [];
}

class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardSuccess extends DashboardState {
  final List<ProjectEntity> projects;
  final List<TaskEntity> myTasks;
  final TaskSummary orgSummary;
  final TaskSummary mySummary;
  final bool isFromCache;
  final DateTime? cachedAt;

  const DashboardSuccess({
    required this.projects,
    required this.myTasks,
    required this.orgSummary,
    required this.mySummary,
    this.isFromCache = false,
    this.cachedAt,
  });

  /// The work worth surfacing first: open tasks assigned to me, most urgent and
  /// soonest-due at the top.
  List<TaskEntity> get focusTasks {
    final open = myTasks.where((task) => !task.status.isComplete).toList()
      ..sort((a, b) {
        final byPriority = b.priority.weight.compareTo(a.priority.weight);
        if (byPriority != 0) return byPriority;
        final aDue = a.dueDate;
        final bDue = b.dueDate;
        if (aDue == null && bDue == null) return 0;
        if (aDue == null) return 1;
        if (bDue == null) return -1;
        return aDue.compareTo(bDue);
      });
    return open.take(5).toList();
  }

  @override
  List<Object?> get props =>
      [projects, myTasks, orgSummary, mySummary, isFromCache, cachedAt];
}

class DashboardEmpty extends DashboardState {
  const DashboardEmpty();
}

class DashboardFailure extends DashboardState {
  final String message;
  final bool isOffline;

  const DashboardFailure(this.message, {this.isOffline = false});

  @override
  List<Object?> get props => [message, isOffline];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

/// The home screen's read model. It composes the projects and tasks use cases
/// rather than adding a dashboard endpoint — the numbers are derived from the
/// same data every other screen shows, so they cannot disagree with it.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetProjectsUseCase _getProjects;
  final GetTasksUseCase _getTasks;
  final DataChangeBus _dataChanges;

  late final StreamSubscription<DataDomain> _changeSubscription;

  String _orgId = '';
  String _userId = '';

  DashboardBloc(this._getProjects, this._getTasks, this._dataChanges)
      : super(const DashboardInitial()) {
    on<DashboardRequested>(_onRequested);

    _changeSubscription = _dataChanges.onChangedIn(DataDomain.projects).listen((_) {
      if (_orgId.isEmpty) return;
      add(DashboardRequested(orgId: _orgId, userId: _userId, isRefresh: true));
    });
  }

  @override
  Future<void> close() {
    _changeSubscription.cancel();
    return super.close();
  }

  Future<void> _onRequested(
    DashboardRequested event,
    Emitter<DashboardState> emit,
  ) async {
    _orgId = event.orgId;
    _userId = event.userId;
    if (!event.isRefresh) emit(const DashboardLoading());
    try {
      final projects = await _getProjects(event.orgId);
      final tasks = await _getTasks(orgId: event.orgId);

      if (projects.data.isEmpty && tasks.data.isEmpty) {
        emit(const DashboardEmpty());
        return;
      }

      final mine = tasks.data
          .where((task) => task.assigneeId == event.userId)
          .toList();

      emit(DashboardSuccess(
        projects: projects.data,
        myTasks: mine,
        orgSummary: TaskSummary.from(tasks.data),
        mySummary: TaskSummary.from(mine),
        isFromCache: projects.isFromCache || tasks.isFromCache,
        cachedAt: tasks.cachedAt ?? projects.cachedAt,
      ));
    } catch (error) {
      final api = toApiException(error);
      emit(DashboardFailure(
        ErrorPresenter.message(api),
        isOffline: ErrorPresenter.isOffline(api),
      ));
    }
  }
}
