import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/date_picker_field.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/developer_log/presentation/providers/developer_log_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';

class DeveloperLogFormSheet extends ConsumerStatefulWidget {
  const DeveloperLogFormSheet({
    super.key,
    required this.initialProjectId,
    this.initialDate,
    this.existingLog,
  });

  final String initialProjectId;
  final DateTime? initialDate;
  final DeveloperLogEntity? existingLog;

  static Future<void> show(
    BuildContext context, {
    required String initialProjectId,
    DateTime? initialDate,
    DeveloperLogEntity? existingLog,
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
      builder: (_) => DeveloperLogFormSheet(
        initialProjectId: initialProjectId,
        initialDate: initialDate,
        existingLog: existingLog,
      ),
    );
  }

  @override
  ConsumerState<DeveloperLogFormSheet> createState() =>
      _DeveloperLogFormSheetState();
}

class _DeveloperLogFormSheetState extends ConsumerState<DeveloperLogFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _summaryController;
  late final TextEditingController _completedController;
  late final TextEditingController _problemsController;
  late final TextEditingController _pendingController;
  late final TextEditingController _hoursController;
  late final TextEditingController _minutesController;
  late final TextEditingController _notesController;

  late String _projectId;
  late DateTime _logDate;
  bool _isSaving = false;

  bool get _isEditing => widget.existingLog != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingLog;
    _projectId = existing?.projectId ?? widget.initialProjectId;
    _logDate = existing?.logDate ?? widget.initialDate ?? DateTime.now();

    final totalMins = existing?.timeSpentMinutes ?? 60;
    final hrs = totalMins ~/ 60;
    final mins = totalMins % 60;

    _summaryController =
        TextEditingController(text: existing?.workSummary ?? '');
    _completedController =
        TextEditingController(text: existing?.completedWork ?? '');
    _problemsController =
        TextEditingController(text: existing?.problemsEncountered ?? '');
    _pendingController =
        TextEditingController(text: existing?.pendingWork ?? '');
    _hoursController = TextEditingController(text: '$hrs');
    _minutesController = TextEditingController(text: '$mins');
    _notesController =
        TextEditingController(text: existing?.additionalNotes ?? '');
  }

  @override
  void dispose() {
    _summaryController.dispose();
    _completedController.dispose();
    _problemsController.dispose();
    _pendingController.dispose();
    _hoursController.dispose();
    _minutesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final hrs = int.tryParse(_hoursController.text.trim()) ?? 0;
    final mins = int.tryParse(_minutesController.text.trim()) ?? 0;
    if (hrs < 0 || mins < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Time spent cannot be negative.'),
        ),
      );
      return;
    }

    final totalMinutes = (hrs * 60) + mins;
    setState(() => _isSaving = true);

    try {
      final actions = ref.read(developerLogActionsProvider);
      final input = DeveloperLogInput(
        projectId: _projectId,
        logDate: _logDate,
        workSummary: _summaryController.text.trim(),
        completedWork: _completedController.text.trim(),
        problemsEncountered: _problemsController.text.trim(),
        pendingWork: _pendingController.text.trim(),
        timeSpentMinutes: totalMinutes,
        additionalNotes: _notesController.text.trim(),
      );

      if (_isEditing) {
        await actions.updateLog(widget.existingLog!.id, input);
      } else {
        await actions.createLog(input);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Developer log updated.' : 'Developer log recorded.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save log: $error')),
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
                        _isEditing ? 'Edit Developer Log' : 'New Developer Log',
                        style: context.textTheme.headlineSmall,
                      ),
                    ),
                    AppButton(
                      label: _isEditing ? 'Save' : 'Record Log',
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
                        projectsAsync.when(
                          data: (projects) {
                            if (projects.isEmpty) return const SizedBox.shrink();
                            final validId = projects
                                    .any((p) => p.project.id == _projectId)
                                ? _projectId
                                : projects.first.project.id;
                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppConstants.spaceSm,
                              ),
                              child: DropdownButtonFormField<String>(
                                initialValue: validId,
                                decoration: const InputDecoration(
                                  labelText: 'Project',
                                ),
                                items: projects
                                    .map(
                                      (p) => DropdownMenuItem<String>(
                                        value: p.project.id,
                                        child: Text(p.project.name),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _projectId = v);
                                  }
                                },
                              ),
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                        DatePickerField(
                          label: 'Log Date',
                          value: _logDate,
                          dateFormat: prefs.dateFormat,
                          onChanged: (d) {
                            if (d != null) setState(() => _logDate = d);
                          },
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _summaryController,
                          autofocus: !_isEditing,
                          decoration: const InputDecoration(
                            labelText: 'Work Summary *',
                            hintText:
                                'e.g., Built Markdown editor & syntax-highlighted snippet preview',
                          ),
                          validator: (v) => AppValidators.requiredText(
                            v,
                            fieldName: 'Work summary',
                            maxLength: 220,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _hoursController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Hours Spent',
                                  hintText: 'e.g., 3',
                                ),
                              ),
                            ),
                            const SizedBox(width: AppConstants.spaceSm),
                            Expanded(
                              child: TextFormField(
                                controller: _minutesController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Minutes Spent',
                                  hintText: 'e.g., 30',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _completedController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Completed Work',
                            hintText: 'Commits, modules, or endpoints finished today...',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _problemsController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Problems Encountered',
                            hintText: 'Bugs, build issues, or architectural blockers...',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _pendingController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Pending Work / Next Steps',
                            hintText: 'Tasks queued for next development session...',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _notesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Additional Notes (Optional)',
                            hintText: 'Any extra context or learnings...',
                          ),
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
