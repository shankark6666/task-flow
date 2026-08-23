import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/core/error/api_exception.dart';
import 'package:task_flow/core/error/error_presenter.dart';
import 'package:task_flow/core/events/data_change_bus.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/projects/domain/usecases/projects_usecases.dart';

/// One state for both create and edit — the only difference is whether an
/// existing project was loaded first.
class ProjectFormState extends Equatable {
  final bool isLoading;
  final bool isSubmitting;
  final ProjectEntity? project;
  final ProjectEntity? saved;
  final String? loadError;
  final String? submitError;

  /// Server-side field rejections, so a 422 lands under the right input.
  final Map<String, String> fieldErrors;

  const ProjectFormState({
    this.isLoading = false,
    this.isSubmitting = false,
    this.project,
    this.saved,
    this.loadError,
    this.submitError,
    this.fieldErrors = const {},
  });

  bool get isEditing => project != null;

  ProjectFormState copyWith({
    bool? isLoading,
    bool? isSubmitting,
    ProjectEntity? project,
    ProjectEntity? saved,
    String? loadError,
    String? submitError,
    Map<String, String>? fieldErrors,
  }) =>
      ProjectFormState(
        isLoading: isLoading ?? this.isLoading,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        project: project ?? this.project,
        saved: saved,
        loadError: loadError,
        submitError: submitError,
        fieldErrors: fieldErrors ?? const {},
      );

  @override
  List<Object?> get props => [
        isLoading,
        isSubmitting,
        project,
        saved,
        loadError,
        submitError,
        fieldErrors,
      ];
}

class ProjectFormCubit extends Cubit<ProjectFormState> {
  final GetProjectUseCase _getProject;
  final CreateProjectUseCase _createProject;
  final UpdateProjectUseCase _updateProject;
  final DataChangeBus _dataChanges;

  ProjectFormCubit(
    this._getProject,
    this._createProject,
    this._updateProject,
    this._dataChanges,
  ) : super(const ProjectFormState());

  /// [projectId] empty means "create" — there is nothing to load.
  Future<void> load(String projectId) async {
    if (projectId.isEmpty) return;
    emit(state.copyWith(isLoading: true));
    try {
      final snapshot = await _getProject(projectId);
      emit(state.copyWith(isLoading: false, project: snapshot.data));
    } catch (error) {
      emit(state.copyWith(
        isLoading: false,
        loadError: ErrorPresenter.message(toApiException(error)),
      ));
    }
  }

  Future<void> submit({
    required String name,
    required String description,
  }) async {
    emit(state.copyWith(isSubmitting: true));
    try {
      final existing = state.project;
      final result = existing == null
          ? await _createProject(name: name, description: description)
          : await _updateProject(
              projectId: existing.id,
              name: name,
              description: description,
            );
      // Announced before the screen pops, so the list underneath is already
      // reloading by the time it is visible again.
      _dataChanges.notify(DataDomain.projects);
      emit(state.copyWith(isSubmitting: false, saved: result));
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
