import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/date_picker_field.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/features/milestones/domain/entities/milestone_entity.dart';
import 'package:dev_track/features/milestones/presentation/providers/milestone_providers.dart';
import 'package:dev_track/features/tasks/presentation/providers/task_providers.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class MilestoneFormSheet extends ConsumerStatefulWidget {
  const MilestoneFormSheet({
    super.key,
    required this.projectId,
    this.existingMilestone,
  });

  final String projectId;
  final MilestoneEntity? existingMilestone;

  static Future<void> show(
    BuildContext context, {
    required String projectId,
    MilestoneEntity? existingMilestone,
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
      builder: (_) => MilestoneFormSheet(
        projectId: projectId,
        existingMilestone: existingMilestone,
      ),
    );
  }

  @override
  ConsumerState<MilestoneFormSheet> createState() => _MilestoneFormSheetState();
}

class _MilestoneFormSheetState extends ConsumerState<MilestoneFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late MilestoneStatus _status;
  late ProjectPriority _priority;
  DateTime? _targetDate;
  late Set<String> _selectedFeatureIds;
  late Set<String> _selectedTaskIds;
  bool _isSaving = false;

  bool get _isEditing => widget.existingMilestone != null;

  static const List<String> _presetTitles = [
    'UI Design Completed',
    'Authentication Completed',
    'API Integration',
    'Testing & QA',
    'Beta Release',
    'Production Release',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingMilestone;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _status = existing?.status ?? MilestoneStatus.planned;
    _priority = existing?.priority ?? ProjectPriority.normal;
    _targetDate = existing?.targetDate;
    _selectedFeatureIds =
        Set<String>.from(existing?.linkedFeatureIds ?? const <String>[]);
    _selectedTaskIds =
        Set<String>.from(existing?.linkedTaskIds ?? const <String>[]);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final actions = ref.read(milestoneActionsProvider);
      final input = MilestoneInput(
        projectId: widget.projectId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _status,
        priority: _priority,
        targetDate: _targetDate,
        featureIds: _selectedFeatureIds.toList(),
        taskIds: _selectedTaskIds.toList(),
      );

      if (_isEditing) {
        await actions.updateMilestone(widget.existingMilestone!.id, input);
      } else {
        await actions.createMilestone(input);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Milestone updated.' : 'Milestone created.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save milestone: $error')),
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
    final featuresAsync =
        ref.watch(projectFeaturesStreamProvider(widget.projectId));
    final tasksAsync = ref.watch(projectTasksStreamProvider(widget.projectId));
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppConstants.spaceMd,
            AppConstants.spaceMd,
            AppConstants.spaceMd,
            AppConstants.spaceMd + bottomInset,
          ),
          child: Form(
            key: _formKey,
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing ? 'Edit Milestone' : 'New Milestone',
                        style: context.textTheme.headlineSmall,
                      ),
                    ),
                    AppButton(
                      label: _isEditing ? 'Save' : 'Create',
                      icon: Icons.check_rounded,
                      isCompact: true,
                      isLoading: _isSaving,
                      onPressed: _save,
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Divider(color: colors.border),
                const SizedBox(height: AppConstants.spaceSm),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: _titleController,
                          autofocus: !_isEditing,
                          decoration: const InputDecoration(
                            labelText: 'Milestone Title *',
                            hintText: 'e.g., Beta Release',
                          ),
                          validator: (v) => AppValidators.requiredText(
                            v,
                            fieldName: 'Milestone title',
                            maxLength: 140,
                          ),
                        ),
                        if (!_isEditing) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _presetTitles
                                .map(
                                  (preset) => ActionChip(
                                    label: Text(preset),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () =>
                                        _titleController.text = preset,
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Deliverables & Exit Criteria',
                            hintText:
                                'Define what must be ready for this milestone...',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<MilestoneStatus>(
                                initialValue: _status,
                                decoration:
                                    const InputDecoration(labelText: 'Status'),
                                items: MilestoneStatus.values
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
                                decoration: const InputDecoration(
                                  labelText: 'Priority',
                                ),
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
                        DatePickerField(
                          label: 'Target Date',
                          value: _targetDate,
                          dateFormat: prefs.dateFormat,
                          onChanged: (d) => setState(() => _targetDate = d),
                        ),
                        featuresAsync.when(
                          data: (features) {
                            if (features.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: AppConstants.spaceMd),
                                Text(
                                  'Associate Features (${_selectedFeatureIds.length})',
                                  style: context.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: features.map((f) {
                                    final selected =
                                        _selectedFeatureIds.contains(f.id);
                                    return FilterChip(
                                      label: Text(
                                        f.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      selected: selected,
                                      onSelected: (val) {
                                        setState(() {
                                          if (val) {
                                            _selectedFeatureIds.add(f.id);
                                          } else {
                                            _selectedFeatureIds.remove(f.id);
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                              ],
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                        tasksAsync.when(
                          data: (tasks) {
                            if (tasks.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: AppConstants.spaceMd),
                                Text(
                                  'Associate Tasks (${_selectedTaskIds.length})',
                                  style: context.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: tasks.map((t) {
                                    final selected =
                                        _selectedTaskIds.contains(t.id);
                                    return FilterChip(
                                      label: Text(
                                        t.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      selected: selected,
                                      onSelected: (val) {
                                        setState(() {
                                          if (val) {
                                            _selectedTaskIds.add(t.id);
                                          } else {
                                            _selectedTaskIds.remove(t.id);
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                                ),
                              ],
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
