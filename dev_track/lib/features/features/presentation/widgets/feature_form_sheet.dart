import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/date_picker_field.dart';
import 'package:dev_track/features/features/domain/entities/feature_entity.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/shared/enums/project_enums.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class FeatureFormSheet extends ConsumerStatefulWidget {
  const FeatureFormSheet({
    super.key,
    required this.projectId,
    this.existingFeature,
    this.initialStatus = FeatureStatus.upcoming,
  });

  final String projectId;
  final FeatureEntity? existingFeature;
  final FeatureStatus initialStatus;

  static Future<void> show(
    BuildContext context, {
    required String projectId,
    FeatureEntity? existingFeature,
    FeatureStatus initialStatus = FeatureStatus.upcoming,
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
      builder: (_) => FeatureFormSheet(
        projectId: projectId,
        existingFeature: existingFeature,
        initialStatus: initialStatus,
      ),
    );
  }

  @override
  ConsumerState<FeatureFormSheet> createState() => _FeatureFormSheetState();
}

class _FeatureFormSheetState extends ConsumerState<FeatureFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _effortController;

  late FeatureStatus _status;
  late ProjectPriority _priority;
  DateTime? _startDate;
  DateTime? _dueDate;
  bool _isSaving = false;

  bool get _isEditing => widget.existingFeature != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingFeature;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _effortController = TextEditingController(
      text: existing?.estimatedEffortHours != null
          ? existing!.estimatedEffortHours.toString()
          : '',
    );
    _status = existing?.status ?? widget.initialStatus;
    _priority = existing?.priority ?? ProjectPriority.normal;
    _startDate = existing?.startDate;
    _dueDate = existing?.dueDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _effortController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final effortText = _effortController.text.trim();
    double? parsedEffort;
    if (effortText.isNotEmpty) {
      parsedEffort = double.tryParse(effortText);
      if (parsedEffort == null || parsedEffort < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a valid non-negative number for effort hours.'),
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final controller = ref.read(featureActionsProvider);
      final input = FeatureInput(
        projectId: widget.projectId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        status: _status,
        priority: _priority,
        releaseId: widget.existingFeature?.releaseId,
        milestoneId: widget.existingFeature?.milestoneId,
        estimatedEffortHours: parsedEffort,
        startDate: _startDate,
        dueDate: _dueDate,
      );

      if (_isEditing) {
        await controller.updateFeature(widget.existingFeature!.id, input);
      } else {
        await controller.createFeature(input);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Feature updated.' : 'Feature added.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save feature: $error')),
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
                  _isEditing ? 'Edit Feature' : 'New Feature',
                  style: context.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppConstants.spaceMd),
                TextFormField(
                  controller: _titleController,
                  autofocus: !_isEditing,
                  decoration: const InputDecoration(
                    labelText: 'Feature Title *',
                    hintText: 'e.g., Offline SQLite Backup & Restore',
                  ),
                  validator: (v) => AppValidators.requiredText(
                    v,
                    fieldName: 'Feature title',
                    maxLength: 140,
                  ),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                TextFormField(
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Specification & Acceptance Criteria',
                    hintText: 'Describe functional requirements and edge cases...',
                  ),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<FeatureStatus>(
                        initialValue: _status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: FeatureStatus.values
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
                        decoration: const InputDecoration(labelText: 'Priority'),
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
                TextFormField(
                  controller: _effortController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Estimated Effort (Hours)',
                    hintText: 'e.g., 6.5',
                  ),
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: DatePickerField(
                        label: 'Start Date',
                        value: _startDate,
                        dateFormat: prefs.dateFormat,
                        onChanged: (d) => setState(() => _startDate = d),
                      ),
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: DatePickerField(
                        label: 'Due Date',
                        value: _dueDate,
                        dateFormat: prefs.dateFormat,
                        onChanged: (d) => setState(() => _dueDate = d),
                      ),
                    ),
                  ],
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
                      label: _isEditing ? 'Save Changes' : 'Create Feature',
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
