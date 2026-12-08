import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/bugs/domain/entities/bug_entity.dart';
import 'package:dev_track/features/bugs/presentation/providers/bug_providers.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class BugFormSheet extends ConsumerStatefulWidget {
  const BugFormSheet({
    super.key,
    required this.initialProjectId,
    this.allowProjectSelection = false,
    this.existingBug,
  });

  final String initialProjectId;
  final bool allowProjectSelection;
  final BugEntity? existingBug;

  static Future<void> show(
    BuildContext context, {
    required String initialProjectId,
    bool allowProjectSelection = false,
    BugEntity? existingBug,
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
      builder: (_) => BugFormSheet(
        initialProjectId: initialProjectId,
        allowProjectSelection: allowProjectSelection,
        existingBug: existingBug,
      ),
    );
  }

  @override
  ConsumerState<BugFormSheet> createState() => _BugFormSheetState();
}

class _BugFormSheetState extends ConsumerState<BugFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();

  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _stepsController;
  late final TextEditingController _expectedController;
  late final TextEditingController _actualController;
  late final TextEditingController _affectedVersionController;
  late final TextEditingController _resolutionNotesController;

  late String _projectId;
  String? _featureId;
  late BugSeverity _severity;
  late BugPriority _priority;
  late BugStatus _status;
  final List<String> _pendingScreenshotPaths = [];
  bool _isSaving = false;

  bool get _isEditing => widget.existingBug != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBug;
    _projectId = existing?.projectId ?? widget.initialProjectId;
    _featureId = existing?.featureId;
    _severity = existing?.severity ?? BugSeverity.medium;
    _priority = existing?.priority ?? BugPriority.normal;
    _status = existing?.status ?? BugStatus.open;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');
    _stepsController =
        TextEditingController(text: existing?.stepsToReproduce ?? '');
    _expectedController =
        TextEditingController(text: existing?.expectedResult ?? '');
    _actualController =
        TextEditingController(text: existing?.actualResult ?? '');
    _affectedVersionController =
        TextEditingController(text: existing?.affectedVersion ?? '');
    _resolutionNotesController =
        TextEditingController(text: existing?.resolutionNotes ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _stepsController.dispose();
    _expectedController.dispose();
    _actualController.dispose();
    _affectedVersionController.dispose();
    _resolutionNotesController.dispose();
    super.dispose();
  }

  Future<void> _pickScreenshots() async {
    try {
      final picked = await _imagePicker.pickMultiImage(imageQuality: 90);
      if (picked.isEmpty || !mounted) return;
      setState(() {
        for (final file in picked) {
          if (!_pendingScreenshotPaths.contains(file.path)) {
            _pendingScreenshotPaths.add(file.path);
          }
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to select images: $error')),
      );
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final controller = ref.read(bugActionsProvider);
      final input = BugInput(
        projectId: _projectId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        stepsToReproduce: _stepsController.text.trim(),
        expectedResult: _expectedController.text.trim(),
        actualResult: _actualController.text.trim(),
        severity: _severity,
        priority: _priority,
        status: _status,
        featureId: _featureId,
        releaseId: widget.existingBug?.releaseId,
        affectedVersion: _affectedVersionController.text.trim(),
        resolutionNotes: _resolutionNotesController.text.trim(),
        pendingAttachmentPaths: List<String>.from(_pendingScreenshotPaths),
      );

      if (_isEditing) {
        await controller.updateBug(widget.existingBug!.id, input);
      } else {
        await controller.createBug(input);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Bug updated.' : 'Bug reported.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save bug: $error')),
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
    final projectsAsync = ref.watch(allProjectsStreamProvider);
    final featuresAsync = ref.watch(projectFeaturesStreamProvider(_projectId));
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
                        _isEditing ? 'Edit Bug Report' : 'Report Bug',
                        style: context.textTheme.headlineSmall,
                      ),
                    ),
                    AppButton(
                      label: _isEditing ? 'Save' : 'Submit Bug',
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
                        if (widget.allowProjectSelection)
                          projectsAsync.when(
                            data: (projects) {
                              if (projects.isEmpty) {
                                return const SizedBox.shrink();
                              }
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
                            labelText: 'Bug Title *',
                            hintText:
                                'e.g., Crash when parsing empty LRC timestamp line',
                          ),
                          validator: (v) => AppValidators.requiredText(
                            v,
                            fieldName: 'Bug title',
                            maxLength: 160,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<BugSeverity>(
                                initialValue: _severity,
                                decoration: const InputDecoration(
                                  labelText: 'Severity',
                                ),
                                items: BugSeverity.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setState(() => _severity = v);
                                },
                              ),
                            ),
                            const SizedBox(width: AppConstants.spaceSm),
                            Expanded(
                              child: DropdownButtonFormField<BugPriority>(
                                initialValue: _priority,
                                decoration: const InputDecoration(
                                  labelText: 'Priority',
                                ),
                                items: BugPriority.values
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
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<BugStatus>(
                                initialValue: _status,
                                decoration: const InputDecoration(
                                  labelText: 'Status',
                                ),
                                items: BugStatus.values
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
                              child: TextFormField(
                                controller: _affectedVersionController,
                                decoration: const InputDecoration(
                                  labelText: 'Affected Version',
                                  hintText: 'e.g., 1.2.0',
                                ),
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
                                labelText: 'Related Feature (Optional)',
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
                        TextFormField(
                          controller: _descriptionController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Summary / Context',
                            hintText:
                                'Environment details, device model, or stack trace notes...',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _stepsController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Steps to Reproduce',
                            hintText: '1. Open player\n2. Load song without timestamps\n3. Tap lyrics',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _expectedController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Expected Result',
                            hintText: 'What should happen under normal behavior?',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _actualController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Actual Result',
                            hintText: 'What actually happened?',
                          ),
                        ),
                        if (_status.isResolved ||
                            _resolutionNotesController.text.isNotEmpty) ...[
                          const SizedBox(height: AppConstants.spaceSm),
                          TextFormField(
                            controller: _resolutionNotesController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Solution / Resolution Notes',
                              hintText:
                                  'Root cause and fix details...',
                            ),
                          ),
                        ],
                        const SizedBox(height: AppConstants.spaceMd),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Screenshot Attachments',
                              style: context.textTheme.labelMedium,
                            ),
                            AppButton(
                              label: 'Attach Screenshot',
                              icon: Icons.add_photo_alternate_outlined,
                              variant: AppButtonVariant.secondary,
                              isCompact: true,
                              onPressed: _pickScreenshots,
                            ),
                          ],
                        ),
                        if (_pendingScreenshotPaths.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _pendingScreenshotPaths
                                .map(
                                  (path) => TechnologyChip(
                                    label: p.basename(path),
                                    onDeleted: () => setState(
                                      () => _pendingScreenshotPaths.remove(path),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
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
