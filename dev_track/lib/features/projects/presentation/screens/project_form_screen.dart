import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/date_picker_field.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/projects/domain/entities/project_entity.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/project_enums.dart';

class ProjectFormScreen extends ConsumerStatefulWidget {
  const ProjectFormScreen({
    super.key,
    this.projectId,
  });

  final String? projectId;

  bool get isEditing => projectId != null;

  @override
  ConsumerState<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends ConsumerState<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _languageInputController;
  late final TextEditingController _techInputController;
  late final TextEditingController _githubUrlController;
  late final TextEditingController _liveUrlController;
  late final TextEditingController _clientNameController;
  late final TextEditingController _additionalInfoController;

  String _iconName = 'code';
  String _colorHex = '#2563EB';
  ProjectPlatform _platform = ProjectPlatform.flutter;
  String? _categoryId;
  ProjectStatus _status = ProjectStatus.planning;
  ProjectPriority _priority = ProjectPriority.normal;
  ProgressStrategy _progressStrategy = ProgressStrategy.weighted;
  double _manualProgress = 0.0;

  DateTime? _startDate;
  DateTime? _expectedCompletionDate;
  DateTime? _actualCompletionDate;

  final List<String> _languages = [];
  final List<String> _technologies = [];

  bool _isLoadingExisting = false;
  bool _isSaving = false;

  static const List<String> _suggestedLanguages = [
    'Dart',
    'Swift',
    'Kotlin',
    'TypeScript',
    'JavaScript',
    'Python',
    'Go',
    'Rust',
    'C++',
    'SQL',
  ];

  static const List<String> _suggestedTechnologies = [
    'Flutter',
    'SwiftUI',
    'UIKit',
    'Jetpack Compose',
    'React',
    'Next.js',
    'Node.js',
    'Riverpod',
    'Drift / SQLite',
    'Docker',
    'PostgreSQL',
    'GraphQL',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _languageInputController = TextEditingController();
    _techInputController = TextEditingController();
    _githubUrlController = TextEditingController();
    _liveUrlController = TextEditingController();
    _clientNameController = TextEditingController();
    _additionalInfoController = TextEditingController();

    if (widget.isEditing) {
      _loadExistingProject();
    } else {
      _startDate = DateTime.now();
    }
  }

  Future<void> _loadExistingProject() async {
    setState(() => _isLoadingExisting = true);
    final repo = ref.read(projectRepositoryProvider);
    final existing = await repo.getProjectById(widget.projectId!);
    if (!mounted) return;

    if (existing != null) {
      setState(() {
        _nameController.text = existing.name;
        _descriptionController.text = existing.description;
        _iconName = existing.iconName;
        _colorHex = existing.colorHex;
        _platform = existing.platform;
        _categoryId = existing.categoryId;
        _status = existing.status;
        _priority = existing.priority;
        _progressStrategy = existing.progressStrategy;
        _manualProgress = existing.manualProgress ?? 0.0;
        _startDate = existing.startDate;
        _expectedCompletionDate = existing.expectedCompletionDate;
        _actualCompletionDate = existing.actualCompletionDate;
        _githubUrlController.text = existing.githubUrl ?? '';
        _liveUrlController.text = existing.liveUrl ?? '';
        _clientNameController.text = existing.clientName ?? '';
        _additionalInfoController.text = existing.additionalInfo ?? '';
        _languages
          ..clear()
          ..addAll(existing.languages);
        _technologies
          ..clear()
          ..addAll(existing.technologies.map((t) => t.displayLabel));
        _isLoadingExisting = false;
      });
    } else {
      setState(() => _isLoadingExisting = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _languageInputController.dispose();
    _techInputController.dispose();
    _githubUrlController.dispose();
    _liveUrlController.dispose();
    _clientNameController.dispose();
    _additionalInfoController.dispose();
    super.dispose();
  }

  void _addLanguage(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    if (!_languages.any((e) => e.toLowerCase() == trimmed.toLowerCase())) {
      setState(() => _languages.add(trimmed));
    }
    _languageInputController.clear();
  }

  void _addTechnology(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    if (!_technologies.any((e) => e.toLowerCase() == trimmed.toLowerCase())) {
      setState(() => _technologies.add(trimmed));
    }
    _techInputController.clear();
  }

  Future<void> _saveProject() async {
    if (!_formKey.currentState!.validate()) return;

    if (_startDate != null &&
        _expectedCompletionDate != null &&
        _expectedCompletionDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expected completion date cannot be before start date.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final controller = ref.read(projectActionsProvider);
      final input = ProjectInput(
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        iconName: _iconName,
        colorHex: _colorHex,
        platform: _platform,
        languages: List<String>.from(_languages),
        technologies: List<String>.from(_technologies),
        categoryId: _categoryId,
        status: _status,
        priority: _priority,
        startDate: _startDate,
        expectedCompletionDate: _expectedCompletionDate,
        actualCompletionDate: _actualCompletionDate,
        githubUrl: _githubUrlController.text.trim(),
        liveUrl: _liveUrlController.text.trim(),
        clientName: _clientNameController.text.trim(),
        additionalInfo: _additionalInfoController.text.trim(),
        progressStrategy: _progressStrategy,
        manualProgress:
            _progressStrategy == ProgressStrategy.manual ? _manualProgress : null,
      );

      if (widget.isEditing) {
        await controller.updateProject(widget.projectId!, input);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project updated.')),
        );
        context.pop();
      } else {
        final newId = await controller.createProject(input);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Project created.')),
        );
        context.go('/projects/$newId');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save project: $error')),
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
    final categoriesAsync = ref.watch(projectCategoriesProvider);
    final selectedBrandColor = ProjectIconHelper.colorFromHex(_colorHex);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Project' : 'New Project'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AppButton(
              label: widget.isEditing ? 'Save Changes' : 'Create Project',
              icon: Icons.check_rounded,
              isCompact: true,
              isLoading: _isSaving,
              onPressed: _isLoadingExisting ? null : _saveProject,
            ),
          ),
        ],
      ),
      body: _isLoadingExisting
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: ListView(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    children: [
                      // Section 1: Identity & Visuals
                      Text('Project Identity', style: context.textTheme.titleSmall),
                      const SizedBox(height: AppConstants.spaceXs),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _nameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Project Name *',
                                hintText: 'e.g., DevTrack Mobile Workspace',
                              ),
                              validator: (v) => AppValidators.requiredText(
                                v,
                                fieldName: 'Project name',
                                maxLength: 100,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            TextFormField(
                              controller: _descriptionController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Description',
                                hintText:
                                    'Summarize architecture, core problem solved, and scope...',
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            Text('Icon', style: context.textTheme.labelMedium),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: ProjectIconHelper.iconOptions.map((opt) {
                                final isSelected = _iconName == opt.name;
                                return InkWell(
                                  onTap: () =>
                                      setState(() => _iconName = opt.name),
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusMd,
                                  ),
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? selectedBrandColor.withValues(
                                              alpha: 0.16,
                                            )
                                          : colors.surfaceElevated,
                                      borderRadius: BorderRadius.circular(
                                        AppConstants.radiusMd,
                                      ),
                                      border: Border.all(
                                        color: isSelected
                                            ? selectedBrandColor
                                            : colors.border,
                                        width: isSelected ? 1.5 : 1,
                                      ),
                                    ),
                                    child: Icon(
                                      opt.icon,
                                      size: 19,
                                      color: isSelected
                                          ? selectedBrandColor
                                          : colors.textSecondary,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            Text('Accent Tag', style: context.textTheme.labelMedium),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children:
                                  ProjectIconHelper.colorHexOptions.map((hex) {
                                final swatchColor =
                                    ProjectIconHelper.colorFromHex(hex);
                                final isSelected =
                                    _colorHex.toUpperCase() == hex.toUpperCase();
                                return InkWell(
                                  onTap: () => setState(() => _colorHex = hex),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: swatchColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isSelected
                                            ? colors.textPrimary
                                            : Colors.transparent,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: isSelected
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 16,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // Section 2: Classification & Lifecycle
                      Text(
                        'Classification & Status',
                        style: context.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth >= 560;
                                final platformField =
                                    DropdownButtonFormField<ProjectPlatform>(
                                  initialValue: _platform,
                                  decoration: const InputDecoration(
                                    labelText: 'Platform',
                                  ),
                                  items: ProjectPlatform.values
                                      .map(
                                        (p) => DropdownMenuItem(
                                          value: p,
                                          child: Text(p.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _platform = value);
                                    }
                                  },
                                );

                                final categoryField = categoriesAsync.when(
                                  data: (categories) =>
                                      DropdownButtonFormField<String?>(
                                    initialValue: categories.any(
                                            (c) => c.id == _categoryId)
                                        ? _categoryId
                                        : null,
                                    decoration: const InputDecoration(
                                      labelText: 'Category',
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Uncategorized'),
                                      ),
                                      ...categories.map(
                                        (c) => DropdownMenuItem<String?>(
                                          value: c.id,
                                          child: Text(c.name),
                                        ),
                                      ),
                                    ],
                                    onChanged: (value) =>
                                        setState(() => _categoryId = value),
                                  ),
                                  loading: () => const SizedBox(
                                    height: 48,
                                    child: Center(
                                      child: LinearProgressIndicator(),
                                    ),
                                  ),
                                  error: (_, __) => const SizedBox.shrink(),
                                );

                                if (isWide) {
                                  return Row(
                                    children: [
                                      Expanded(child: platformField),
                                      const SizedBox(width: AppConstants.spaceSm),
                                      Expanded(child: categoryField),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    platformField,
                                    const SizedBox(height: AppConstants.spaceSm),
                                    categoryField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth >= 560;
                                final statusField =
                                    DropdownButtonFormField<ProjectStatus>(
                                  initialValue: _status,
                                  decoration: const InputDecoration(
                                    labelText: 'Status',
                                  ),
                                  items: ProjectStatus.values
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _status = value;
                                        if (value == ProjectStatus.completed &&
                                            _actualCompletionDate == null) {
                                          _actualCompletionDate = DateTime.now();
                                        }
                                      });
                                    }
                                  },
                                );

                                final priorityField =
                                    DropdownButtonFormField<ProjectPriority>(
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
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() => _priority = value);
                                    }
                                  },
                                );

                                if (isWide) {
                                  return Row(
                                    children: [
                                      Expanded(child: statusField),
                                      const SizedBox(width: AppConstants.spaceSm),
                                      Expanded(child: priorityField),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    statusField,
                                    const SizedBox(height: AppConstants.spaceSm),
                                    priorityField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            DropdownButtonFormField<ProgressStrategy>(
                              initialValue: _progressStrategy,
                              decoration: const InputDecoration(
                                labelText: 'Progress Calculation Strategy',
                              ),
                              items: ProgressStrategy.values
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s.label),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _progressStrategy = value);
                                }
                              },
                            ),
                            if (_progressStrategy == ProgressStrategy.manual) ...[
                              const SizedBox(height: AppConstants.spaceSm),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Manual Completion',
                                    style: context.textTheme.labelMedium,
                                  ),
                                  Text(
                                    '${_manualProgress.round()}%',
                                    style: AppTextStyles.codeStyle(
                                      color: colors.accent,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Slider(
                                value: _manualProgress,
                                min: 0,
                                max: 100,
                                divisions: 100,
                                onChanged: (val) =>
                                    setState(() => _manualProgress = val),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // Section 3: Languages & Technologies
                      Text(
                        'Languages & Technology Stack',
                        style: context.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Programming Languages',
                              style: context.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _languageInputController,
                                    decoration: const InputDecoration(
                                      hintText: 'Add language (e.g., Dart, Swift)',
                                    ),
                                    onSubmitted: _addLanguage,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppButton(
                                  label: 'Add',
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () => _addLanguage(
                                    _languageInputController.text,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _suggestedLanguages
                                  .where(
                                    (lang) => !_languages.any(
                                      (e) =>
                                          e.toLowerCase() == lang.toLowerCase(),
                                    ),
                                  )
                                  .map(
                                    (lang) => ActionChip(
                                      label: Text('+ $lang'),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _addLanguage(lang),
                                    ),
                                  )
                                  .toList(),
                            ),
                            if (_languages.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _languages
                                    .map(
                                      (lang) => TechnologyChip(
                                        label: lang,
                                        onDeleted: () => setState(
                                          () => _languages.remove(lang),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            const SizedBox(height: AppConstants.spaceMd),
                            Divider(color: colors.border),
                            const SizedBox(height: AppConstants.spaceMd),
                            Text(
                              'Frameworks, Libraries & Tools',
                              style: context.textTheme.labelMedium,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _techInputController,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Add technology (e.g., Riverpod, Drift)',
                                    ),
                                    onSubmitted: _addTechnology,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppButton(
                                  label: 'Add',
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () =>
                                      _addTechnology(_techInputController.text),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: _suggestedTechnologies
                                  .where(
                                    (tech) => !_technologies.any(
                                      (e) =>
                                          e.toLowerCase() == tech.toLowerCase(),
                                    ),
                                  )
                                  .map(
                                    (tech) => ActionChip(
                                      label: Text('+ $tech'),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _addTechnology(tech),
                                    ),
                                  )
                                  .toList(),
                            ),
                            if (_technologies.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _technologies
                                    .map(
                                      (tech) => TechnologyChip(
                                        label: tech,
                                        onDeleted: () => setState(
                                          () => _technologies.remove(tech),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // Section 4: Schedule & Dates
                      Text('Timeline & Dates', style: context.textTheme.titleSmall),
                      const SizedBox(height: AppConstants.spaceXs),
                      AppCard(
                        child: Column(
                          children: [
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth >= 560;
                                final startField = DatePickerField(
                                  label: 'Start Date',
                                  value: _startDate,
                                  dateFormat: prefs.dateFormat,
                                  onChanged: (d) =>
                                      setState(() => _startDate = d),
                                );
                                final targetField = DatePickerField(
                                  label: 'Expected Completion',
                                  value: _expectedCompletionDate,
                                  dateFormat: prefs.dateFormat,
                                  onChanged: (d) => setState(
                                    () => _expectedCompletionDate = d,
                                  ),
                                );
                                if (isWide) {
                                  return Row(
                                    children: [
                                      Expanded(child: startField),
                                      const SizedBox(width: AppConstants.spaceSm),
                                      Expanded(child: targetField),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    startField,
                                    const SizedBox(height: AppConstants.spaceSm),
                                    targetField,
                                  ],
                                );
                              },
                            ),
                            if (_status == ProjectStatus.completed ||
                                _actualCompletionDate != null) ...[
                              const SizedBox(height: AppConstants.spaceSm),
                              DatePickerField(
                                label: 'Actual Completion Date',
                                value: _actualCompletionDate,
                                dateFormat: prefs.dateFormat,
                                onChanged: (d) =>
                                    setState(() => _actualCompletionDate = d),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // Section 5: Links & Client Metadata
                      Text(
                        'Repository, Links & Metadata',
                        style: context.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      AppCard(
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _githubUrlController,
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                labelText: 'GitHub Repository URL',
                                hintText: 'https://github.com/username/repo',
                              ),
                              validator: (v) => AppValidators.optionalUrl(
                                v,
                                fieldName: 'GitHub repository URL',
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            TextFormField(
                              controller: _liveUrlController,
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                labelText: 'Live Application / Store URL',
                                hintText: 'https://your-app.example.com',
                              ),
                              validator: (v) => AppValidators.optionalUrl(
                                v,
                                fieldName: 'Live URL',
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            TextFormField(
                              controller: _clientNameController,
                              decoration: const InputDecoration(
                                labelText: 'Client / Organization (Optional)',
                                hintText: 'e.g., Internal Product or Client Name',
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            TextFormField(
                              controller: _additionalInfoController,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Additional Notes (Optional)',
                                hintText:
                                    'Deployment targets, bundle IDs, environment constraints...',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceXl),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppButton(
                            label: 'Cancel',
                            variant: AppButtonVariant.secondary,
                            onPressed: _isSaving ? null : () => context.pop(),
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          AppButton(
                            label: widget.isEditing
                                ? 'Save Changes'
                                : 'Create Project',
                            icon: Icons.check_rounded,
                            isLoading: _isSaving,
                            onPressed: _saveProject,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.space2xl),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
