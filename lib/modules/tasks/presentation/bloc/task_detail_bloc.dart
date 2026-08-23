import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/core/presentation/action_feedback.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/entities/user_entity.dart';
import 'package:task_flow/modules/organization/domain/usecases/organization_usecases.dart';
import 'package:task_flow/modules/tasks/domain/entities/comment_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';

// ── Events ───────────────────────────────────────────────────────────────────

sealed class TaskDetailEvent extends Equatable {
  const TaskDetailEvent();

  @override
  List<Object?> get props => const [];
}

class TaskDetailRequested extends TaskDetailEvent {
  final String taskId;
  final String orgId;
  final bool isRefresh;

  const TaskDetailRequested({
    required this.taskId,
    required this.orgId,
    this.isRefresh = false,
  });

  @override
  List<Object?> get props => [taskId, orgId, isRefresh];
}

class TaskDetailStatusChanged extends TaskDetailEvent {
  final TaskStatus status;

  const TaskDetailStatusChanged(this.status);

  @override
  List<Object?> get props => [status];
}

class TaskDetailPriorityChanged extends TaskDetailEvent {
  final TaskPriority priority;

  const TaskDetailPriorityChanged(this.priority);

  @override
  List<Object?> get props => [priority];
}

/// A null [assigneeId] unassigns.
class TaskDetailAssigneeChanged extends TaskDetailEvent {
  final String? assigneeId;

  const TaskDetailAssigneeChanged(this.assigneeId);

  @override
  List<Object?> get props => [assigneeId];
}

class TaskDetailDeleteRequested extends TaskDetailEvent {
  const TaskDetailDeleteRequested();
}

// ── States ───────────────────────────────────────────────────────────────────

sealed class TaskDetailState extends Equatable {
  const TaskDetailState();

  ActionFeedback? get feedback => null;

  @override
  List<Object?> get props => const [];
}

class TaskDetailInitial extends TaskDetailState {
  const TaskDetailInitial();
}

class TaskDetailLoading extends TaskDetailState {
  const TaskDetailLoading();
}

class TaskDetailSuccess extends TaskDetailState {
  final TaskEntity task;
  final List<OrgMemberEntity> members;
  final List<CommentEntity> comments;
  final bool isFromCache;
  final DateTime? cachedAt;
  final bool isBusy;

  /// Set once the task is gone, so the page can pop itself exactly once.
  final bool isDeleted;

  @override
  final ActionFeedback? feedback;

  const TaskDetailSuccess({
    required this.task,
    required this.members,
    required this.comments,
    this.isFromCache = false,
    this.cachedAt,
    this.isBusy = false,
    this.isDeleted = false,
    this.feedback,
  });

  UserEntity? get assignee => members
      .where((member) => member.user.id == task.assigneeId)
      .map((member) => member.user)
      .firstOrNull;

  UserEntity? authorOf(CommentEntity comment) => members
      .where((member) => member.user.id == comment.authorId)
      .map((member) => member.user)
      .firstOrNull;

  TaskDetailSuccess copyWith({
    TaskEntity? task,
    List<CommentEntity>? comments,
    bool? isBusy,
    bool? isDeleted,
    ActionFeedback? feedback,
  }) =>
      TaskDetailSuccess(
        task: task ?? this.task,
        members: members,
        comments: comments ?? this.comments,
        isFromCache: isFromCache,
        cachedAt: cachedAt,
        isBusy: isBusy ?? this.isBusy,
        isDeleted: isDeleted ?? this.isDeleted,
        feedback: feedback,
      );

  @override
  List<Object?> get props => [
        task,
        members,
        comments,
        isFromCache,
        cachedAt,
        isBusy,
        isDeleted,
        feedback,
      ];
}

class TaskDetailFailure extends TaskDetailState {
  final String message;
  final bool isOffline;
  final bool isNotFound;

  const TaskDetailFailure(
    this.message, {
    this.isOffline = false,
    this.isNotFound = false,
  });

  @override
  List<Object?> get props => [message, isOffline, isNotFound];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────

/// One task, everything about it: the task itself, the people who could own it,
/// and its comments.
///
/// Members are loaded here rather than by the picker, so opening the assignment
/// sheet is instant and works from cache when offline.
class TaskDetailBloc extends Bloc<TaskDetailEvent, TaskDetailState> {
  final GetTaskUseCase _getTask;
  final GetOrgMembersUseCase _getMembers;
  final GetTaskCommentsUseCase _getComments;
  final UpdateTaskUseCase _updateTask;
  final AssignTaskUseCase _assignTask;
  final DeleteTaskUseCase _deleteTask;
  final DataChangeBus _dataChanges;

  String _orgId = '';
  String _taskId = '';
  int _feedbackId = 0;

  TaskDetailBloc(
    this._getTask,
    this._getMembers,
    this._getComments,
    this._updateTask,
    this._assignTask,
    this._deleteTask,
    this._dataChanges,
  ) : super(const TaskDetailInitial()) {
    on<TaskDetailRequested>(_onRequested);
    on<TaskDetailStatusChanged>(_onStatusChanged);
    on<TaskDetailPriorityChanged>(_onPriorityChanged);
    on<TaskDetailAssigneeChanged>(_onAssigneeChanged);
    on<TaskDetailDeleteRequested>(_onDeleteRequested);
  }

  Future<void> _onRequested(
    TaskDetailRequested event,
    Emitter<TaskDetailState> emit,
  ) async {
    _taskId = event.taskId;
    _orgId = event.orgId;
    if (!event.isRefresh) emit(const TaskDetailLoading());

    try {
      final task = await _getTask(event.taskId);
      final members = await _getMembers(event.orgId);
      final comments = await _getComments(event.taskId);
      emit(TaskDetailSuccess(
        task: task.data,
        members: members.data,
        comments: comments.data,
        isFromCache: task.isFromCache,
        cachedAt: task.cachedAt,
      ));
    } catch (error) {
      final api = toApiException(error);
      emit(TaskDetailFailure(
        ErrorPresenter.message(api),
        isOffline: ErrorPresenter.isOffline(api),
        isNotFound: api is NotFoundException,
      ));
    }
  }

  Future<void> _onStatusChanged(
    TaskDetailStatusChanged event,
    Emitter<TaskDetailState> emit,
  ) =>
      _mutate(
        emit,
        action: () => _updateTask(taskId: _taskId, status: event.status),
        successMessage: 'Moved to ${event.status.label}',
      );

  Future<void> _onPriorityChanged(
    TaskDetailPriorityChanged event,
    Emitter<TaskDetailState> emit,
  ) =>
      _mutate(
        emit,
        action: () => _updateTask(taskId: _taskId, priority: event.priority),
        successMessage: 'Priority set to ${event.priority.label}',
      );

  Future<void> _onAssigneeChanged(
    TaskDetailAssigneeChanged event,
    Emitter<TaskDetailState> emit,
  ) =>
      _mutate(
        emit,
        action: () => _assignTask(
          taskId: _taskId,
          orgId: _orgId,
          assigneeId: event.assigneeId,
        ),
        successMessage: event.assigneeId == null
            ? 'Task unassigned'
            : 'Assignment updated',
      );

  Future<void> _onDeleteRequested(
    TaskDetailDeleteRequested event,
    Emitter<TaskDetailState> emit,
  ) async {
    final current = state;
    if (current is! TaskDetailSuccess) return;
    emit(current.copyWith(isBusy: true));
    try {
      await _deleteTask(_taskId);
      _dataChanges.notify(DataDomain.tasks);
      emit(current.copyWith(
        isBusy: false,
        isDeleted: true,
        feedback: _feedback('Task deleted'),
      ));
    } catch (error) {
      emit(current.copyWith(
        isBusy: false,
        feedback: _feedback(
          ErrorPresenter.message(toApiException(error)),
          isError: true,
        ),
      ));
    }
  }

  Future<void> _mutate(
    Emitter<TaskDetailState> emit, {
    required Future<TaskEntity> Function() action,
    required String successMessage,
  }) async {
    final current = state;
    if (current is! TaskDetailSuccess) return;
    emit(current.copyWith(isBusy: true));
    try {
      final task = await action();
      _dataChanges.notify(DataDomain.tasks);
      emit(current.copyWith(
        task: task,
        isBusy: false,
        feedback: _feedback(successMessage),
      ));
    } catch (error) {
      emit(current.copyWith(
        isBusy: false,
        feedback: _feedback(
          ErrorPresenter.message(toApiException(error)),
          isError: true,
        ),
      ));
    }
  }

  ActionFeedback _feedback(String message, {bool isError = false}) =>
      ActionFeedback(id: ++_feedbackId, message: message, isError: isError);
}
