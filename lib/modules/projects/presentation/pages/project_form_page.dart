import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/utils/validators.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/modules/projects/presentation/bloc/project_form_cubit.dart';
import 'package:task_flow/theme/app_theme.dart';

/// Create and edit share one screen.
///
/// [projectId] empty means "create" — the route carries a String because links
/// are strings, and an empty one is the least surprising way to say "no id yet".
class ProjectFormPage extends StatelessWidget {
  final String projectId;

  const ProjectFormPage({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<ProjectFormCubit>()..load(projectId),
        child: _ProjectFormView(isEditing: projectId.isNotEmpty),
      );
}

class _ProjectFormView extends StatefulWidget {
  final bool isEditing;

  const _ProjectFormView({required this.isEditing});

  @override
  State<_ProjectFormView> createState() => _ProjectFormViewState();
}

class _ProjectFormViewState extends State<_ProjectFormView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _prefilled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<ProjectFormCubit>().submit(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit project' : 'New project'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => sl<AppState>().pop(),
        ),
      ),
      body: BlocConsumer<ProjectFormCubit, ProjectFormState>(
        listener: (context, state) {
          // Fill the fields once, when the project arrives — never on every
          // rebuild, or typing would be overwritten.
          final project = state.project;
          if (project != null && !_prefilled) {
            _prefilled = true;
            _nameController.text = project.name;
            _descriptionController.text = project.description;
          }
          if (state.saved != null) {
            showAppSnackBar(
              context,
              widget.isEditing ? 'Project updated' : 'Project created',
            );
            sl<AppState>().pop();
          }
          if (state.submitError != null) {
            showAppSnackBar(context, state.submitError!, isError: true);
          }
        },
        builder: (context, state) {
          if (state.isLoading) return const CenteredLoader();
          if (state.loadError != null) {
            return ErrorView(
              message: state.loadError!,
              onRetry: () => sl<AppState>().pop(),
            );
          }

          return ContentWidth(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.base),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.sentences,
                      enabled: !state.isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Project name',
                        errorText: state.fieldErrors['name'],
                      ),
                      validator: Validators.projectName,
                    ),
                    const SizedBox(height: Spacing.base),
                    TextFormField(
                      controller: _descriptionController,
                      minLines: 3,
                      maxLines: 6,
                      textCapitalization: TextCapitalization.sentences,
                      enabled: !state.isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Description',
                        alignLabelWithHint: true,
                        errorText: state.fieldErrors['description'],
                      ),
                      validator: Validators.description,
                    ),
                    const SizedBox(height: Spacing.lg),
                    FilledButton(
                      onPressed: state.isSubmitting ? null : _submit,
                      child: state.isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              widget.isEditing
                                  ? 'Save changes'
                                  : 'Create project',
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
