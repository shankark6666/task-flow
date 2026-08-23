import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/modules/organization/domain/entities/org_member_entity.dart';
import 'package:task_flow/modules/organization/domain/usecases/organization_usecases.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/domain/usecases/tasks_usecases.dart';

/// Everything the create/edit form needs: the task being edited (if any), the
/// projects it could belong to, and the people it could be assigned to.
class TaskFormState extends Equatable {
  final bool isLoading;
  final bool isSubmitting;
  final TaskEntity? task;
  final List<ProjectEntity> projects;
  final List<OrgMemberEntity> members;
  final TaskEntity? saved;
  final String? loadError;
  final String? submitError;
  final Map<String, String> fieldErrors;

  const TaskFormState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.task,
    this.projects = const [],
    this.members = const [],
    this.saved,
    this.loadError,
    this.submitError,
    this.fieldErrors = const {},
  });

  bool get isEditing => task != null;

  TaskFormState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    TaskEntity? task,
    List<ProjectEntity>? projects,
    List<OrgMemberEntity>? members,
    TaskEntity? saved,
    String? loadError,
    String? submitError,
    Map<String, String>? fieldErrors,
  }) =>
      TaskFormState(
        isLoading: isLoading ?? this.isLoading,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        task: task ?? this.task,
        projects: projects ?? this.projects,
        members: members ?? this.members,
        saved: saved,
        loadError: loadError,
        submitError: submitError,
        fieldErrors: fieldErrors ?? const {},
      );

  @override
  List<Object?> get props => [
        isLoading,
        isSubmitting,
        task,
        projects,
        members,
        saved,
        loadError,
        submitError,
        fieldErrors,
      ];
}

class TaskFormCubit extends Cubit<TaskFormState> {
  final GetTaskUseCase _getTask;
  final GetProjectsUseCase _getProjects;
  final GetOrgMembersUseCase _getMembers;
  final CreateTaskUseCase _createTask;
  final UpdateTaskUseCase _updateTask;
  final AssignTaskUseCase _assignTask;
  final DataChangeBus _dataChanges;

  String _orgId = '';

  TaskFormCubit(
    this._getTask,
    this._getProjects,
    this._getMembers,
    this._createTask,
    this._updateTask,
    this._assignTask,
    this._dataChanges,
  ) : super(const TaskFormState());

  /// [taskId] empty means "create".
  Future<void> load({required String orgId, required String taskId}) async {
    _orgId = orgId;
    emit(state.copyWith(isLoading: true));
    try {
      final projects = await _getProjects(orgId);
      final members = await _getMembers(orgId);
      final task = taskId.isEmpty ? null : (await _getTask(taskId)).data;
      emit(state.copyWith(
        isLoading: false,
        projects: projects.data,
        members: members.data,
        task: task,
      ));
    } catch (error) {
      emit(state.copyWith(
        isLoading: false,
        loadError: ErrorPresenter.message(toApiException(error)),
      ));
    }
  }

  Future<void> submit({
    required String projectId,
    required String title,
    required String description,
    required TaskStatus status,
    required TaskPriority priority,
    String? assigneeId,
    DateTime? dueDate,
  }) async {
    emit(state.copyWith(isSubmitting: true));
    try {
      final existing = state.task;
      if (existing == null) {
        final created = await _createTask(
          projectId: projectId,
          title: title,
          description: description,
          status: status,
          priority: priority,
          assigneeId: assigneeId,
          dueDate: dueDate,
        );
        _dataChanges.notify(DataDomain.tasks);
        emit(state.copyWith(isSubmitting: false, saved: created));
        return;
      }

      var updated = await _updateTask(
        taskId: existing.id,
        title: title,
        description: description,
        status: status,
        priority: priority,
        dueDate: dueDate,
        clearDueDate: dueDate == null,
      );
      // Assignment is a separate endpoint with its own membership rule, so an
      // edit that also changes the owner is two calls, not one fudged payload.
      if (assigneeId != existing.assigneeId) {
        updated = await _assignTask(
          taskId: existing.id,
          orgId: _orgId,
          assigneeId: assigneeId,
        );
      }
      _dataChanges.notify(DataDomain.tasks);
      emit(state.copyWith(isSubmitting: false, saved: updated));
    } catch (error) {
      final api = toApiException(error);
      emit(state.copyWith(
        isSubmitting: false,
        submitError: ErrorPresenter.message(api),
        fieldErrors: api is ValidationException ? api.fieldErrors : const {},
      ));
    }
  }
}
