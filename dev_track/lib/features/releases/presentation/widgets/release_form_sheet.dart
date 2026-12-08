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
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/features/releases/presentation/providers/release_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ReleaseFormSheet extends ConsumerStatefulWidget {
  const ReleaseFormSheet({
    super.key,
    required this.projectId,
    this.existingRelease,
  });

  final String projectId;
  final ReleaseEntity? existingRelease;

  static Future<void> show(
    BuildContext context, {
    required String projectId,
    ReleaseEntity? existingRelease,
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
      builder: (_) => ReleaseFormSheet(
        projectId: projectId,
        existingRelease: existingRelease,
      ),
    );
  }

  @override
  ConsumerState<ReleaseFormSheet> createState() => _ReleaseFormSheetState();
}

class _ReleaseFormSheetState extends ConsumerState<ReleaseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _versionController;
  late final TextEditingController _buildNumberController;
  late final TextEditingController _titleController;
  late final TextEditingController _newFeaturesController;
  late final TextEditingController _bugFixesController;
  late final TextEditingController _improvementsController;
  late final TextEditingController _breakingChangesController;
  late final TextEditingController _releaseNotesController;

  late ReleaseStatus _status;
  DateTime? _releaseDate;
  late Set<String> _selectedFeatureIds;
  late Set<String> _selectedBugIds;
  bool _isSaving = false;

  bool get _isEditing => widget.existingRelease != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingRelease;
    _versionController =
        TextEditingController(text: existing?.versionNumber ?? '');
    _buildNumberController =
        TextEditingController(text: existing?.buildNumber ?? '');
    _titleController = TextEditingController(text: existing?.title ?? '');
    _newFeaturesController =
        TextEditingController(text: existing?.newFeatures ?? '');
    _bugFixesController = TextEditingController(text: existing?.bugFixes ?? '');
    _improvementsController =
        TextEditingController(text: existing?.improvements ?? '');
    _breakingChangesController =
        TextEditingController(text: existing?.breakingChanges ?? '');
    _releaseNotesController =
        TextEditingController(text: existing?.releaseNotes ?? '');

    _status = existing?.status ?? ReleaseStatus.draft;
    _releaseDate = existing?.releaseDate ?? DateTime.now();
    _selectedFeatureIds =
        Set<String>.from(existing?.associatedFeatureIds ?? const <String>[]);
    _selectedBugIds =
        Set<String>.from(existing?.associatedBugIds ?? const <String>[]);
  }

  @override
  void dispose() {
    _versionController.dispose();
    _buildNumberController.dispose();
    _titleController.dispose();
    _newFeaturesController.dispose();
    _bugFixesController.dispose();
    _improvementsController.dispose();
    _breakingChangesController.dispose();
    _releaseNotesController.dispose();
    super.dispose();
  }

  void _populateChangelogFromAssociations() {
    final features =
        ref.read(projectFeaturesStreamProvider(widget.projectId)).valueOrNull ??
            const [];
    final bugs =
        ref.read(projectBugsStreamProvider(widget.projectId)).valueOrNull ??
            const [];

    final chosenFeatureLines = features
        .where((f) => _selectedFeatureIds.contains(f.id))
        .map((f) => '- ${f.title}')
        .join('\n');
    final chosenBugLines = bugs
        .where((b) => _selectedBugIds.contains(b.id))
        .map((b) => '- ${b.title}')
        .join('\n');

    setState(() {
      if (chosenFeatureLines.isNotEmpty) {
        _newFeaturesController.text = chosenFeatureLines;
      }
      if (chosenBugLines.isNotEmpty) {
        _bugFixesController.text = chosenBugLines;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final actions = ref.read(releaseActionsProvider);
      final input = ReleaseInput(
        projectId: widget.projectId,
        versionNumber: _versionController.text.trim(),
        buildNumber: _buildNumberController.text.trim(),
        title: _titleController.text.trim(),
        releaseDate: _releaseDate,
        status: _status,
        newFeatures: _newFeaturesController.text.trim(),
        bugFixes: _bugFixesController.text.trim(),
        improvements: _improvementsController.text.trim(),
        breakingChanges: _breakingChangesController.text.trim(),
        releaseNotes: _releaseNotesController.text.trim(),
        featureIds: _selectedFeatureIds.toList(),
        bugIds: _selectedBugIds.toList(),
      );

      if (_isEditing) {
        await actions.updateRelease(widget.existingRelease!.id, input);
      } else {
        await actions.createRelease(input);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Release updated.' : 'Release created.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save release: $error')),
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
    final bugsAsync = ref.watch(projectBugsStreamProvider(widget.projectId));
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
                        _isEditing ? 'Edit Release' : 'New Release',
                        style: context.textTheme.headlineSmall,
                      ),
                    ),
                    AppButton(
                      label: _isEditing ? 'Save' : 'Create Release',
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
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: _versionController,
                                autofocus: !_isEditing,
                                decoration: const InputDecoration(
                                  labelText: 'Version Number *',
                                  hintText: 'e.g., 1.2.0',
                                ),
                                validator: AppValidators.semanticVersion,
                              ),
                            ),
                            const SizedBox(width: AppConstants.spaceSm),
                            Expanded(
                              child: TextFormField(
                                controller: _buildNumberController,
                                decoration: const InputDecoration(
                                  labelText: 'Build #',
                                  hintText: 'e.g., 42',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Release Title *',
                            hintText: 'e.g., Offline Analytics & Dark Mode Update',
                          ),
                          validator: (v) => AppValidators.requiredText(
                            v,
                            fieldName: 'Release title',
                            maxLength: 140,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<ReleaseStatus>(
                                initialValue: _status,
                                decoration:
                                    const InputDecoration(labelText: 'Status'),
                                items: ReleaseStatus.values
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
                              child: DatePickerField(
                                label: 'Release Date',
                                value: _releaseDate,
                                dateFormat: prefs.dateFormat,
                                onChanged: (d) =>
                                    setState(() => _releaseDate = d),
                              ),
                            ),
                          ],
                        ),

                        // Associate Features & Fixed Bugs
                        featuresAsync.when(
                          data: (features) {
                            if (features.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: AppConstants.spaceMd),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Associated Features (${_selectedFeatureIds.length})',
                                      style: context.textTheme.labelMedium,
                                    ),
                                    if (_selectedFeatureIds.isNotEmpty ||
                                        _selectedBugIds.isNotEmpty)
                                      AppButton(
                                        label: 'Auto-Fill Changelog',
                                        icon: Icons.auto_awesome_outlined,
                                        variant: AppButtonVariant.ghost,
                                        isCompact: true,
                                        onPressed:
                                            _populateChangelogFromAssociations,
                                      ),
                                  ],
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

                        bugsAsync.when(
                          data: (bugs) {
                            if (bugs.isEmpty) return const SizedBox.shrink();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: AppConstants.spaceMd),
                                Text(
                                  'Associated Bug Fixes (${_selectedBugIds.length})',
                                  style: context.textTheme.labelMedium,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: bugs.map((b) {
                                    final selected =
                                        _selectedBugIds.contains(b.id);
                                    return FilterChip(
                                      label: Text(
                                        b.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      selected: selected,
                                      onSelected: (val) {
                                        setState(() {
                                          if (val) {
                                            _selectedBugIds.add(b.id);
                                          } else {
                                            _selectedBugIds.remove(b.id);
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

                        const SizedBox(height: AppConstants.spaceMd),
                        TextFormField(
                          controller: _newFeaturesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'New Features',
                            hintText: '- Added dark mode\n- Added offline export',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _bugFixesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Bug Fixes',
                            hintText: '- Fixed notification scheduling crash',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _improvementsController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Improvements',
                            hintText: '- Improved startup query performance',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _breakingChangesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Breaking Changes (Optional)',
                            hintText: '- Minimum supported OS version updated',
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        TextFormField(
                          controller: _releaseNotesController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Release Notes & Migration Summary',
                            hintText: 'Deployment instructions or user-facing notes...',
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
