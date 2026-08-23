import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/core/presentation/action_feedback.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_filter.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class TasksEvent extends Equatable {
  const TasksEvent();

  @override
  List<Object?> get props => const [];
}

class TasksRequested extends TasksEvent {
  final String orgId;

  /// Empty means every task in the organization.
  final String projectId;
  final bool isRefresh;

  const TasksRequested({
    required this.orgId,
    this.projectId = '',
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [orgId, projectId, isRefresh];
}

class TasksFilterChanged extends TasksEvent {
  final TaskFilter filter;

  const TasksFilterChanged(this.filter);

  @override
  List<Object?> get props => [filter];
}

class TaskStatusUpdated extends TasksEvent {
  final String taskId;
  final TaskStatus status;

  const TaskStatusUpdated({required this.taskId, required this.status});

  @override
  List<Object?> get props => [taskId, status];
}

class TaskPriorityUpdated extends TasksEvent {
  final String taskId;
  final TaskPriority priority;

  const TaskPriorityUpdated({required this.taskId, required this.priority});

  @override
  List<Object?> get props => [taskId, priority];
}

class TaskDeleted extends TasksEvent {
  final String taskId;

  const TaskDeleted(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class TasksState extends Equatable {
  const TasksState();

  ActionFeedback? get feedback => null;

  TaskFilter get filter => TaskFilter.empty;

  @override
  List<Object?> get props => const [];
}

class TasksInitial extends TasksState {
  const TasksInitial();
}

class TasksLoading extends TasksState {
  const TasksLoading();
}

class TasksSuccess extends TasksState {
  /// Everything fetched, before filtering — kept so changing a filter does not
  /// need another round trip.
  final List<TaskEntity> allTasks;

  /// What the list actually renders.
  final List<TaskEntity> visibleTasks;

  @override
  final TaskFilter filter;

  final bool isFromCache;
  final DateTime? cachedAt;
  final String? busyTaskId;

  @override
  final ActionFeedback? feedback;

  const TasksSuccess({
    required this.allTasks,
    required this.visibleTasks,
    required this.filter,
    this.isFromCache = false,
    this.cachedAt,
    this.busyTaskId,
    this.feedback,
  });

  TasksSuccess copyWith({
    List<TaskEntity>? visibleTasks,
    TaskFilter? filter,
    String? busyTaskId,
    ActionFeedback? feedback,
    bool clearBusy = false,
  }) =>
      TasksSuccess(
        allTasks: allTasks,
        visibleTasks: visibleTasks ?? this.visibleTasks,
        filter: filter ?? this.filter,
        isFromCache: isFromCache,
        cachedAt: cachedAt,
        busyTaskId: clearBusy ? null : (busyTaskId ?? this.busyTaskId),
        feedback: feedback,
      );

  @override
  List<Object?> get props => [
        allTasks,
        visibleTasks,
        filter,
        isFromCache,
        cachedAt,
        busyTaskId,
        feedback,
      ];
}

class TasksEmpty extends TasksState {
  @override
  final TaskFilter filter;

  /// True when there are tasks but the filter hides them all. The screen says
  /// "no matches, clear filters" rather than "create your first task", which
  /// would be wrong and unhelpful.
  final bool isFilteredOut;

  final bool isFromCache;
  final DateTime? cachedAt;

  @override
  final ActionFeedback? feedback;

  const TasksEmpty({
    this.filter = TaskFilter.empty,
    this.isFilteredOut = false,
    this.isFromCache = false,
    this.cachedAt,
    this.feedback,
  });

  @override
  List<Object?> get props =>
      [filter, isFilteredOut, isFromCache, cachedAt, feedback];
}

class TasksFailure extends TasksState {
  final String message;
  final bool isOffline;

  const TasksFailure(this.message, {this.isOffline = false});

  @override
  List<Object?> get props => [message, isOffline];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

/// The task list: one fetch, filtered in memory.
///
/// Filtering never re-queries. The set of tasks in an organization is small,
/// the filter is a domain function, and keeping the unfiltered list in state
/// means toggling a chip is instant and works offline.
class TasksBloc extends Bloc<TasksEvent, TasksState> {
  final GetTasksUseCase _getTasks;
  final UpdateTaskUseCase _updateTask;
  final DeleteTaskUseCase _deleteTask;
  final FilterTasksUseCase _filterTasks;
  final DataChangeBus _dataChanges;

  late final StreamSubscription<DataDomain> _changeSubscription;

  String _orgId = '';
  String _projectId = '';
  TaskFilter _filter = TaskFilter.empty;

  /// The last full response, kept outside the state.
  ///
  /// The state cannot be the source of truth here: once a filter empties the
  /// list, `TasksEmpty` has nothing to widen back out from, and clearing the
  /// filter would strand the user on an empty screen.
  List<TaskEntity> _allTasks = const [];

  int _feedbackId = 0;

  TasksBloc(
    this._getTasks,
    this._updateTask,
    this._deleteTask,
    this._filterTasks,
    this._dataChanges,
  ) : super(const TasksInitial()) {
    on<TasksRequested>(_onRequested);
    on<TasksFilterChanged>(_onFilterChanged);
    on<TaskStatusUpdated>(_onStatusUpdated);
    on<TaskPriorityUpdated>(_onPriorityUpdated);
    on<TaskDeleted>(_onDeleted);

    // A task created or edited on the form route lands here as a refresh, so
    // returning to the list never shows work that is already out of date.
    _changeSubscription = _dataChanges.onChangedIn(DataDomain.tasks).listen((_) {
      if (_orgId.isNotEmpty) {
        add(TasksRequested(
          orgId: _orgId,
          projectId: _projectId,
          isRefresh: true,
        ));
      }
    });
  }

  @override
  Future<void> close() {
    _changeSubscription.cancel();
    return super.close();
  }

  Future<void> _onRequested(
    TasksRequested event,
    Emitter<TasksState> emit,
  ) async {
    _orgId = event.orgId;
    _projectId = event.projectId;
    if (!event.isRefresh) emit(const TasksLoading());
    await _load(emit);
  }

  void _onFilterChanged(TasksFilterChanged event, Emitter<TasksState> emit) {
    _filter = event.filter;
    final current = state;
    _emitList(
      emit,
      _allTasks,
      isFromCache: _isFromCache(current),
      cachedAt: _cachedAt(current),
    );
  }

  Future<void> _onStatusUpdated(
    TaskStatusUpdated event,
    Emitter<TasksState> emit,
  ) =>
      _mutate(
        emit,
        taskId: event.taskId,
        action: () => _updateTask(taskId: event.taskId, status: event.status),
        successMessage: 'Moved to ${event.status.label}',
      );

  Future<void> _onPriorityUpdated(
    TaskPriorityUpdated event,
    Emitter<TasksState> emit,
  ) =>
      _mutate(
        emit,
        taskId: event.taskId,
        action: () =>
            _updateTask(taskId: event.taskId, priority: event.priority),
        successMessage: 'Priority set to ${event.priority.label}',
      );

  Future<void> _onDeleted(TaskDeleted event, Emitter<TasksState> emit) =>
      _mutate(
        emit,
        taskId: event.taskId,
        action: () => _deleteTask(event.taskId),
        successMessage: 'Task deleted',
      );

  Future<void> _mutate(
    Emitter<TasksState> emit, {
    required String taskId,
    required Future<void> Function() action,
    required String successMessage,
  }) async {
    final current = state;
    if (current is TasksSuccess) {
      emit(current.copyWith(busyTaskId: taskId));
    }
    try {
      await action();
      await _load(emit, feedback: _feedback(successMessage));
    } catch (error) {
      final message = ErrorPresenter.message(toApiException(error));
      if (current is TasksSuccess) {
        emit(current.copyWith(
          clearBusy: true,
          feedback: _feedback(message, isError: true),
        ));
      } else {
        emit(TasksFailure(message));
      }
    }
  }

  Future<void> _load(
    Emitter<TasksState> emit, {
    ActionFeedback? feedback,
  }) async {
    try {
      final snapshot = await _getTasks(orgId: _orgId, projectId: _projectId);
      _allTasks = snapshot.data;
      _emitList(
        emit,
        snapshot.data,
        isFromCache: snapshot.isFromCache,
        cachedAt: snapshot.cachedAt,
        feedback: feedback,
      );
    } catch (error) {
      final api = toApiException(error);
      emit(TasksFailure(
        ErrorPresenter.message(api),
        isOffline: ErrorPresenter.isOffline(api),
      ));
    }
  }

  void _emitList(
    Emitter<TasksState> emit,
    List<TaskEntity> all, {
    bool isFromCache = false,
    DateTime? cachedAt,
    ActionFeedback? feedback,
  }) {
    final visible = _filterTasks(all, _filter);
    if (visible.isEmpty) {
      emit(TasksEmpty(
        filter: _filter,
        isFilteredOut: all.isNotEmpty,
        isFromCache: isFromCache,
        cachedAt: cachedAt,
        feedback: feedback,
      ));
      return;
    }
    emit(TasksSuccess(
      allTasks: all,
      visibleTasks: visible,
      filter: _filter,
      isFromCache: isFromCache,
      cachedAt: cachedAt,
      feedback: feedback,
    ));
  }

  bool _isFromCache(TasksState state) => switch (state) {
        TasksSuccess(:final isFromCache) => isFromCache,
        TasksEmpty(:final isFromCache) => isFromCache,
        _ => false,
      };

  DateTime? _cachedAt(TasksState state) => switch (state) {
        TasksSuccess(:final cachedAt) => cachedAt,
        TasksEmpty(:final cachedAt) => cachedAt,
        _ => null,
      };

  ActionFeedback _feedback(String message, {bool isError = false}) =>
      ActionFeedback(id: ++_feedbackId, message: message, isError: isError);
}
