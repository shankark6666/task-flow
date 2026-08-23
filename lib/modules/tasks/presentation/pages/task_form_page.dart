import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_flow/config/router/app_state.dart';
import 'package:task_flow/core/di/service_locator.dart';
import 'package:task_flow/core/utils/date_formats.dart';
import 'package:task_flow/core/utils/validators.dart';
import 'package:task_flow/core/widgets/app_shell.dart';
import 'package:task_flow/core/widgets/app_snack_bar.dart';
import 'package:task_flow/core/widgets/state_views.dart';
import 'package:task_flow/core/widgets/user_avatar.dart';
import 'package:task_flow/modules/auth/domain/entities/auth_session.dart';
import 'package:task_flow/modules/auth/presentation/widgets/session_scope.dart';
import 'package:task_flow/modules/projects/domain/entities/project_entity.dart';
import 'package:task_flow/modules/tasks/domain/entities/task_entity.dart';
import 'package:task_flow/modules/tasks/presentation/bloc/task_form_cubit.dart';
import 'package:task_flow/modules/tasks/presentation/widgets/assignee_picker_sheet.dart';
import 'package:task_flow/theme/app_theme.dart';

/// Create and edit a task.
///
/// [taskId] empty means create; [projectId] preselects the project when the
/// form is opened from inside one.
class TaskFormPage extends StatelessWidget {
  final String projectId;
  final String taskId;

  const TaskFormPage({
    super.key,
    required this.projectId,
    required this.taskId,
  });

  @override
  Widget build(BuildContext context) => SessionScope(
        builder: (context, session) => BlocProvider(
          create: (_) => sl<TaskFormCubit>()
            ..load(orgId: session.orgId, taskId: taskId),
          child: _TaskFormView(
            projectId: projectId,
            isEditing: taskId.isNotEmpty,
            session: session,
          ),
        ),
      );
}

class _TaskFormView extends StatefulWidget {
  final String projectId;
  final bool isEditing;
  final AuthSession session;

  const _TaskFormView({
    required this.projectId,
    required this.isEditing,
    required this.session,
  });

  @override
  State<_TaskFormView> createState() => _TaskFormViewState();
}

class _TaskFormViewState extends State<_TaskFormView> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _projectId;
  TaskStatus _status = TaskStatus.todo;
  TaskPriority _priority = TaskPriority.medium;
  String? _assigneeId;
  DateTime? _dueDate;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _projectId = widget.projectId.isEmpty ? null : widget.projectId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _prefill(TaskEntity task) {
    _prefilled = true;
    _titleController.text = task.title;
    _descriptionController.text = task.description;
    _projectId = task.projectId;
    _status = task.status;
    _priority = task.priority;
    _assigneeId = task.assigneeId;
    _dueDate = task.dueDate;
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickAssignee(TaskFormState state) async {
    final selection = await AssigneePickerSheet.show(
      context,
      members: state.members,
      selectedUserId: _assigneeId,
    );
    if (selection == null) return;
    setState(() => _assigneeId = selection.userId);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_projectId == null) {
      showAppSnackBar(context, 'Pick a project for this task', isError: true);
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<TaskFormCubit>().submit(
          projectId: _projectId!,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          status: _status,
          priority: _priority,
          assigneeId: _assigneeId,
          dueDate: _dueDate,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit task' : 'New task'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => sl<AppState>().pop(),
        ),
      ),
      body: BlocConsumer<TaskFormCubit, TaskFormState>(
        listener: (context, state) {
          final task = state.task;
          if (task != null && !_prefilled) setState(() => _prefill(task));
          if (state.saved != null) {
            showAppSnackBar(
              context,
              widget.isEditing ? 'Task updated' : 'Task created',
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
              onRetry: () => context.read<TaskFormCubit>().load(
                    orgId: widget.session.orgId,
                    taskId: state.task?.id ?? '',
                  ),
            );
          }

          final assignee = state.members
              .where((member) => member.user.id == _assigneeId)
              .map((member) => member.user)
              .firstOrNull;

          return ContentWidth(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Spacing.base),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      enabled: !state.isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        errorText: state.fieldErrors['title'],
                      ),
                      validator: Validators.taskTitle,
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
                    const SizedBox(height: Spacing.base),
                    DropdownButtonFormField<String>(
                      initialValue: _projectId,
                      decoration: InputDecoration(
                        labelText: 'Project',
                        errorText: state.fieldErrors['project_id'],
                      ),
                      items: [
                        for (final ProjectEntity project in state.projects)
                          DropdownMenuItem(
                            value: project.id,
                            child: Text(
                              project.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: state.isSubmitting || widget.isEditing
                          ? null
                          : (value) => setState(() => _projectId = value),
                      validator: (value) =>
                          value == null ? 'Pick a project' : null,
                    ),
                    const SizedBox(height: Spacing.lg),
                    _Label('Status'),
                    Wrap(
                      spacing: Spacing.sm,
                      children: [
                        for (final status in TaskStatus.values)
                          ChoiceChip(
                            label: Text(status.label),
                            selected: _status == status,
                            onSelected: state.isSubmitting
                                ? null
                                : (_) => setState(() => _status = status),
                          ),
                      ],
                    ),
                    const SizedBox(height: Spacing.base),
                    _Label('Priority'),
                    Wrap(
                      spacing: Spacing.sm,
                      children: [
                        for (final priority in TaskPriority.values)
                          ChoiceChip(
                            label: Text(priority.label),
                            selected: _priority == priority,
                            onSelected: state.isSubmitting
                                ? null
                                : (_) => setState(() => _priority = priority),
                          ),
                      ],
                    ),
                    const SizedBox(height: Spacing.lg),
                    Card(
                      child: ListTile(
                        leading: UserAvatar(user: assignee, size: 36),
                        title: Text(assignee?.name ?? 'Unassigned'),
                        subtitle: Text(
                          state.fieldErrors['assignee_id'] ??
                              (assignee?.email ?? 'Tap to assign someone'),
                          style: state.fieldErrors['assignee_id'] == null
                              ? null
                              : TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: state.isSubmitting
                            ? null
                            : () => _pickAssignee(state),
                      ),
                    ),
                    const SizedBox(height: Spacing.md),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.event_outlined),
                        title: Text(
                          _dueDate == null
                              ? 'No due date'
                              : AppDateFormat.full(_dueDate!),
                        ),
                        subtitle: const Text('Due date'),
                        trailing: _dueDate == null
                            ? const Icon(Icons.chevron_right_rounded)
                            : IconButton(
                                tooltip: 'Clear due date',
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () => setState(() => _dueDate = null),
                              ),
                        onTap: state.isSubmitting ? null : _pickDueDate,
                      ),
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
                              widget.isEditing ? 'Save changes' : 'Create task',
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

class _Label extends StatelessWidget {
  final String text;

  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Spacing.sm),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      );
}
