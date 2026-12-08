import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/date_picker_field.dart';
import 'package:dev_track/features/bugs/presentation/providers/bug_providers.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/tasks/domain/entities/task_entity.dart';
import 'package:dev_track/features/tasks/presentation/providers/task_providers.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class TaskFormSheet extends ConsumerStatefulWidget {
  const TaskFormSheet({
    super.key,
    required this.initialProjectId,
    this.allowProjectSelection = false,
    this.existingTask,
    this.initialStatus = TaskStatus.todo,
    this.initialFeatureId,
    this.initialBugId,
  });

  final String initialProjectId;
  final bool allowProjectSelection;
  final TaskEntity? existingTask;
  final TaskStatus initialStatus;
  final String? initialFeatureId;
  final String? initialBugId;

  static Future<void> show(
    BuildContext context, {
    required String initialProjectId,
    bool allowProjectSelection = false,
    TaskEntity? existingTask,
    TaskStatus initialStatus = TaskStatus.todo,
    String? initialFeatureId,
    String? initialBugId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppConstants.radiusXl),
        ),
        side: BorderSide(color: context.colors.borderStrong, width: 1),
      ),
      builder: (_) => TaskFormSheet(
        initialProjectId: initialProjectId,
        allowProjectSelection: allowProjectSelection,
        existingTask: existingTask,
        initialStatus: initialStatus,
        initialFeatureId: initialFeatureId,
        initialBugId: initialBugId,
      ),
    );
  }

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _estimatedMinutesController;
  late final TextEditingController _actualMinutesController;
  late final TextEditingController _notesController;

  late String _projectId;
  String? _featureId;
  String? _bugId;
  late TaskStatus _status;
  late ProjectPriority _priority;
  DateTime? _dueDate;
  bool _isSaving = false;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTask;
    _projectId = existing?.projectId ?? widget.initialProjectId;
    _featureId = existing?.featureId ?? widget.initialFeatureId;
    _bugId = existing?.bugId ?? widget.initialBugId;
    _status = existing?.status ?? widget.initialStatus;
    _priority = existing?.priority ?? ProjectPriority.normal;
    _dueDate = existing?.dueDate;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _estimatedMinutesController = TextEditingController(
      text: existing?.estimatedMinutes != null
          ? existing!.estimatedMinutes.toString()
          : '',
    );
    _actualMinutesController = TextEditingController(
      text: existing?.actualMinutes != null
          ? existing!.actualMinutes.toString()
          : '',
    );
    _notesController = TextEditingController(text: existing?.notes ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _estimatedMinutesController.dispose();
    _actualMinutesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int? _parseOptionalInt(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 0) return -1;
    return parsed;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final estMins = _parseOptionalInt(_estimatedMinutesController.text);
    final actMins = _parseOptionalInt(_actualMinutesController.text);
    if (estMins == -1 || actMins == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Duration fields must be valid non-negative minutes.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final controller = ref.read(taskActionsProvider);
      final input = TaskInput(
        projectId: _projectId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _status,
        priority: _priority,
        featureId: _featureId,
        bugId: _bugId,
        milestoneId: widget.existingTask?.milestoneId,
        dueDate: _dueDate,
        estimatedMinutes: estMins,
        actualMinutes: actMins,
        notes: _notesController.text.trim(),
      );

      if (_isEditing) {
        await controller.updateTask(widget.existingTask!.id, input);
      } else {
        await controller.createTask(input);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Task updated.' : 'Task created.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save task: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final projectsAsync = ref.watch(allProjectsStreamProvider);
    final featuresAsync = ref.watch(projectFeaturesStreamProvider(_projectId));
    final bugsAsync = ref.watch(projectBugsStreamProvider(_projectId));
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppConstants.spaceMd,
          AppConstants.spaceMd,
          AppConstants.spaceMd,
          AppConstants.spaceMd + bottomInset,
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceMd),
                Text(
                  _isEditing ? 'Edit Task' : 'New Task',
                  style: context.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppConstants.spaceMd),
                if (widget.allowProjectSelection)
                  projectsAsync.when(
                    data: (projects) {
                      if (projects.isEmpty) return const SizedBox.shrink();
                      final validId =
                          projects.any((p) => p.project.id == _projectId)
                              ? _projectId
                              : projects.first.project.id;
                      return Padding(
                        padding:
                            const EdgeInsets.only(bottom: AppConstants.spaceSm),
                        child: DropdownButtonFormField<String>(
                          initialValue: validId,
                          decoration:
                              const InputDecoration(labelText: 'Project'),
                          items: projects
                              .map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.project.id,
                                  child: Text(item.project.name),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null && value != _projectId) {
                              setState(() {
                                _projectId = value;
                                _featureId = null;
                                _bugId = null;
                              });
                            }
                          },
                        ),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                TextFormField(
                  controller: _titleController,
                  autofocus: !_isEditing,
                  decoration: const InputDecoration(
                    labelText: 'Task Title *',
                    hintText: 'e.g., Implement Drift migration test cases',
                  ),
                  validator: (v) => AppValidators.requiredText(
                    v,
                    fieldName: 'Task title',
                    maxLength: 160,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Implementation steps or checklist details...',
                  ),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<TaskStatus>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: TaskStatus.values
                            .map(
                              (s) => DropdownMenuItem(
                                value: s,
                                child: Text(s.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _status = v);
                        },
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: DropdownButtonFormField<ProjectPriority>(
                        initialValue: _priority,
                        decoration:
                            const InputDecoration(labelText: 'Priority'),
                        items: ProjectPriority.values
                            .map(
                              (p) => DropdownMenuItem(
                                value: p,
                                child: Text(p.label),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _priority = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceSm),
                featuresAsync.when(
                  data: (features) {
                    final validFeatureId =
                        features.any((f) => f.id == _featureId)
                            ? _featureId
                            : null;
                    return DropdownButtonFormField<String?>(
                      initialValue: validFeatureId,
                      decoration: const InputDecoration(
                        labelText: 'Linked Feature (Optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...features.map(
                          (f) => DropdownMenuItem<String?>(
                            value: f.id,
                            child: Text(
                              f.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _featureId = v),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                bugsAsync.when(
                  data: (bugs) {
                    final validBugId =
                        bugs.any((b) => b.id == _bugId) ? _bugId : null;
                    return DropdownButtonFormField<String?>(
                      initialValue: validBugId,
                      decoration: const InputDecoration(
                        labelText: 'Linked Bug (Optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('None'),
                        ),
                        ...bugs.map(
                          (b) => DropdownMenuItem<String?>(
                            value: b.id,
                            child: Text(
                              b.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _bugId = v),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                DatePickerField(
                  label: 'Due Date',
                  value: _dueDate,
                  dateFormat: prefs.dateFormat,
                  onChanged: (d) => setState(() => _dueDate = d),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _estimatedMinutesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Est. Minutes',
                          hintText: 'e.g., 45',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: TextFormField(
                        controller: _actualMinutesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Actual Minutes',
                          hintText: 'e.g., 60',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceSm),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Additional Notes (Optional)',
                    hintText: 'Blockers, file paths, or verification notes...',
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.secondary,
                      onPressed:
                          _isSaving ? null : () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    AppButton(
                      label: _isEditing ? 'Save Changes' : 'Create Task',
                      icon: Icons.check_rounded,
                      isLoading: _isSaving,
                      onPressed: _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
