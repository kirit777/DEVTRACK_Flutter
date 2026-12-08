import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/utils/validators.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/features/presentation/providers/feature_providers.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/features/notes/presentation/providers/note_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';
import 'package:dev_track/shared/widgets/markdown_code_renderer.dart';

enum _EditorPaneMode { edit, preview, split }

class NoteEditorScreen extends ConsumerStatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.noteId,
    this.initialProjectId,
    this.allowProjectSelection = false,
  });

  final String? noteId;
  final String? initialProjectId;
  final bool allowProjectSelection;

  @override
  ConsumerState<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends ConsumerState<NoteEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _tagController;

  String? _activeNoteId;
  late String _projectId;
  String? _featureId;
  NoteCategory _category = NoteCategory.technical;
  String _codeLanguage = 'dart';
  bool _isPinned = false;
  final List<String> _tags = [];
  List<NoteAttachmentItem> _attachments = [];

  _EditorPaneMode _paneMode = _EditorPaneMode.edit;
  Timer? _autosaveTimer;
  bool _isLoading = false;
  bool _isSaving = false;
  String _saveStatusLabel = 'Draft';

  static const List<String> _supportedCodeLanguages = [
    'dart',
    'swift',
    'kotlin',
    'typescript',
    'javascript',
    'python',
    'sql',
    'json',
    'yaml',
    'bash',
    'go',
    'rust',
  ];

  @override
  void initState() {
    super.initState();
    _activeNoteId = widget.noteId;
    _projectId = widget.initialProjectId ?? '';
    _titleController = TextEditingController();
    _contentController = TextEditingController();
    _tagController = TextEditingController();

    _titleController.addListener(_scheduleAutosave);
    _contentController.addListener(_onContentChanged);

    if (_activeNoteId != null) {
      _loadExistingNote(_activeNoteId!);
    }
  }

  Future<void> _loadExistingNote(String noteId) async {
    setState(() => _isLoading = true);
    final note = await ref.read(noteRepositoryProvider).getNoteById(noteId);
    if (!mounted) return;

    if (note != null) {
      _titleController.removeListener(_scheduleAutosave);
      _contentController.removeListener(_onContentChanged);

      setState(() {
        _projectId = note.projectId;
        _featureId = note.featureId;
        _titleController.text = note.title;
        _contentController.text = note.content;
        _category = note.category;
        _codeLanguage = (note.codeLanguage != null &&
                _supportedCodeLanguages.contains(note.codeLanguage))
            ? note.codeLanguage!
            : 'dart';
        _isPinned = note.isPinned;
        _tags
          ..clear()
          ..addAll(note.tags);
        _attachments = note.attachments;
        _saveStatusLabel = 'Saved';
        _isLoading = false;
      });

      _titleController.addListener(_scheduleAutosave);
      _contentController.addListener(_onContentChanged);
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _onContentChanged() {
    if (_paneMode != _EditorPaneMode.edit && mounted) {
      setState(() {});
    }
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    if (_projectId.isEmpty || _titleController.text.trim().isEmpty) return;

    if (_saveStatusLabel != 'Unsaved...' && mounted) {
      setState(() => _saveStatusLabel = 'Unsaved...');
    }

    _autosaveTimer = Timer(const Duration(milliseconds: 900), () {
      _performSave(recordActivity: false, silent: true);
    });
  }

  Future<bool> _performSave({
    required bool recordActivity,
    required bool silent,
  }) async {
    if (!silent && !_formKey.currentState!.validate()) return false;
    final title = _titleController.text.trim();
    if (title.isEmpty || _projectId.isEmpty) return false;

    if (mounted) {
      setState(() {
        _isSaving = true;
        _saveStatusLabel = 'Saving...';
      });
    }

    try {
      final actions = ref.read(noteActionsProvider);
      final input = NoteInput(
        projectId: _projectId,
        title: title,
        content: _contentController.text,
        category: _category,
        featureId: _featureId,
        tags: List<String>.from(_tags),
        codeLanguage: _category == NoteCategory.codeSnippets
            ? _codeLanguage
            : _codeLanguage,
        isPinned: _isPinned,
      );

      if (_activeNoteId == null) {
        final createdId = await actions.createNote(input);
        _activeNoteId = createdId;
      } else {
        await actions.updateNote(
          _activeNoteId!,
          input,
          recordActivity: recordActivity,
        );
      }

      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveStatusLabel = 'Saved';
        });
      }
      return true;
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveStatusLabel = 'Save failed';
        });
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to save note: $error')),
          );
        }
      }
      return false;
    }
  }

  void _insertMarkdownSyntax(String prefix, [String suffix = '']) {
    final selection = _contentController.selection;
    final text = _contentController.text;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final selected = text.substring(start, end);
    final replacement = '$prefix$selected$suffix';

    _contentController.value = TextEditingValue(
      text: text.replaceRange(start, end, replacement),
      selection: TextSelection.collapsed(
        offset: start + prefix.length + selected.length,
      ),
    );
  }

  void _addTag(String raw) {
    final cleaned = raw.trim().replaceFirst('#', '');
    if (cleaned.isEmpty) return;
    if (!_tags.any((t) => t.toLowerCase() == cleaned.toLowerCase())) {
      setState(() => _tags.add(cleaned));
      _scheduleAutosave();
    }
    _tagController.clear();
  }

  Future<void> _attachFiles() async {
    if (_activeNoteId == null) {
      final saved = await _performSave(recordActivity: true, silent: false);
      if (!saved || _activeNoteId == null) return;
    }

    try {
      final result = await FilePicker.platform.pickFiles(allowMultiple: true);
      final paths =
          result?.paths.whereType<String>().toList() ?? const <String>[];
      if (paths.isEmpty) return;

      await ref
          .read(noteActionsProvider)
          .addAttachments(_activeNoteId!, paths);
      final refreshed =
          await ref.read(noteRepositoryProvider).getNoteById(_activeNoteId!);
      if (!mounted || refreshed == null) return;
      setState(() => _attachments = refreshed.attachments);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to attach file: $error')),
      );
    }
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    _titleController.removeListener(_scheduleAutosave);
    _contentController.removeListener(_onContentChanged);
    _titleController.dispose();
    _contentController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final projectsAsync = ref.watch(allProjectsStreamProvider);

    if (_projectId.isEmpty) {
      final projects = projectsAsync.valueOrNull ?? const [];
      if (projects.isNotEmpty) {
        _projectId = projects.first.project.id;
      }
    }

    final featuresAsync = _projectId.isNotEmpty
        ? ref.watch(projectFeaturesStreamProvider(_projectId))
        : const AsyncValue.data(<dynamic>[]);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: Text(
                _activeNoteId == null ? 'New Note' : 'Technical Note',
                style: context.textTheme.headlineSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colors.border, width: 1),
              ),
              child: Text(
                _saveStatusLabel,
                style: AppTextStyles.codeStyle(
                  color: _saveStatusLabel == 'Saved'
                      ? colors.success
                      : colors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _isPinned ? 'Unpin Note' : 'Pin Note',
            icon: Icon(
              _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
              color: _isPinned ? colors.accent : null,
            ),
            onPressed: () {
              setState(() => _isPinned = !_isPinned);
              _scheduleAutosave();
            },
          ),
          IconButton(
            tooltip: 'Copy Content',
            icon: const Icon(Icons.copy_rounded),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _contentController.text));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Note copied to clipboard.')),
              );
            },
          ),
          if (_activeNoteId != null)
            IconButton(
              tooltip: 'Delete Note',
              icon: Icon(Icons.delete_outline_rounded, color: colors.danger),
              onPressed: () async {
                final confirmed = await AppConfirmationDialog.show(
                  context,
                  title: 'Delete Note',
                  message: 'Delete this note permanently?',
                  confirmLabel: 'Delete',
                  isDestructive: true,
                );
                if (!confirmed || !context.mounted) return;
                _autosaveTimer?.cancel();
                await ref.read(noteActionsProvider).deleteNote(_activeNoteId!);
                if (!context.mounted) return;
                context.pop();
              },
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AppButton(
              label: 'Done',
              icon: Icons.check_rounded,
              isCompact: true,
              isLoading: _isSaving,
              onPressed: () async {
                _autosaveTimer?.cancel();
                final ok =
                    await _performSave(recordActivity: true, silent: false);
                if (ok && context.mounted) {
                  context.pop();
                }
              },
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppConstants.maxContentWidth,
                  ),
                  child: ListView(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    children: [
                      // Metadata Card
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (widget.allowProjectSelection)
                              projectsAsync.when(
                                data: (projects) {
                                  if (projects.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  final validId = projects.any(
                                          (p) => p.project.id == _projectId)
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
                                        if (v != null && v != _projectId) {
                                          setState(() {
                                            _projectId = v;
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
                              autofocus: _activeNoteId == null,
                              style: context.textTheme.titleLarge,
                              decoration: const InputDecoration(
                                labelText: 'Note Title *',
                                hintText:
                                    'e.g., Drift Schema Migration Strategy & Indexes',
                              ),
                              validator: (v) => AppValidators.requiredText(
                                v,
                                fieldName: 'Note title',
                                maxLength: 180,
                              ),
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final isWide = constraints.maxWidth >= 640;
                                final categoryField =
                                    DropdownButtonFormField<NoteCategory>(
                                  initialValue: _category,
                                  decoration: const InputDecoration(
                                    labelText: 'Category',
                                  ),
                                  items: NoteCategory.values
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c,
                                          child: Text(c.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _category = v);
                                      _scheduleAutosave();
                                    }
                                  },
                                );

                                final langField =
                                    DropdownButtonFormField<String>(
                                  initialValue: _codeLanguage,
                                  decoration: const InputDecoration(
                                    labelText: 'Default Code Syntax',
                                  ),
                                  items: _supportedCodeLanguages
                                      .map(
                                        (lang) => DropdownMenuItem(
                                          value: lang,
                                          child: Text(lang.toUpperCase()),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _codeLanguage = v);
                                      _scheduleAutosave();
                                    }
                                  },
                                );

                                if (isWide) {
                                  return Row(
                                    children: [
                                      Expanded(child: categoryField),
                                      const SizedBox(width: AppConstants.spaceSm),
                                      Expanded(child: langField),
                                    ],
                                  );
                                }
                                return Column(
                                  children: [
                                    categoryField,
                                    const SizedBox(height: AppConstants.spaceSm),
                                    langField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            featuresAsync.when(
                              data: (features) {
                                final validFeatureId = features.any(
                                        (f) => f.id == _featureId)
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
                                  onChanged: (v) {
                                    setState(() => _featureId = v);
                                    _scheduleAutosave();
                                  },
                                );
                              },
                              loading: () => const SizedBox.shrink(),
                              error: (_, __) => const SizedBox.shrink(),
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _tagController,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'Add tag (e.g., architecture, sqlite, api)',
                                    ),
                                    onSubmitted: _addTag,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppButton(
                                  label: 'Add Tag',
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () =>
                                      _addTag(_tagController.text),
                                ),
                              ],
                            ),
                            if (_tags.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _tags
                                    .map(
                                      (tag) => TechnologyChip(
                                        label: '#$tag',
                                        onDeleted: () {
                                          setState(() => _tags.remove(tag));
                                          _scheduleAutosave();
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceMd),

                      // Editor Mode Switcher & Markdown Formatting Toolbar
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _ToolbarChip(
                                    label: 'H2',
                                    onTap: () => _insertMarkdownSyntax('## '),
                                  ),
                                  const SizedBox(width: 6),
                                  _ToolbarChip(
                                    label: 'Bold',
                                    onTap: () =>
                                        _insertMarkdownSyntax('**', '**'),
                                  ),
                                  const SizedBox(width: 6),
                                  _ToolbarChip(
                                    label: 'Inline Code',
                                    onTap: () =>
                                        _insertMarkdownSyntax('`', '`'),
                                  ),
                                  const SizedBox(width: 6),
                                  _ToolbarChip(
                                    label: 'Code Block',
                                    onTap: () => _insertMarkdownSyntax(
                                      '```$_codeLanguage\n',
                                      '\n```',
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  _ToolbarChip(
                                    label: 'List',
                                    onTap: () => _insertMarkdownSyntax('- '),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SegmentedButton<_EditorPaneMode>(
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment(
                                value: _EditorPaneMode.edit,
                                label: Text('Write'),
                              ),
                              ButtonSegment(
                                value: _EditorPaneMode.preview,
                                label: Text('Preview'),
                              ),
                              ButtonSegment(
                                value: _EditorPaneMode.split,
                                label: Text('Split'),
                              ),
                            ],
                            selected: {_paneMode},
                            onSelectionChanged: (sel) =>
                                setState(() => _paneMode = sel.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceXs),

                      // Editor & Preview Panes
                      if (_paneMode == _EditorPaneMode.edit)
                        _MarkdownInputBox(
                          controller: _contentController,
                          isCodeMode: _category == NoteCategory.codeSnippets,
                        )
                      else if (_paneMode == _EditorPaneMode.preview)
                        AppCard(
                          padding: const EdgeInsets.all(AppConstants.spaceMd),
                          child: MarkdownCodeRenderer(
                            content: _contentController.text,
                            defaultCodeLanguage: _codeLanguage,
                            forceCodeSnippet:
                                _category == NoteCategory.codeSnippets,
                          ),
                        )
                      else
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final sideBySide = constraints.maxWidth >= 760;
                            final editorPane = _MarkdownInputBox(
                              controller: _contentController,
                              isCodeMode:
                                  _category == NoteCategory.codeSnippets,
                            );
                            final previewPane = AppCard(
                              padding:
                                  const EdgeInsets.all(AppConstants.spaceMd),
                              child: MarkdownCodeRenderer(
                                content: _contentController.text,
                                defaultCodeLanguage: _codeLanguage,
                                forceCodeSnippet:
                                    _category == NoteCategory.codeSnippets,
                              ),
                            );

                            if (sideBySide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: editorPane),
                                  const SizedBox(width: AppConstants.spaceSm),
                                  Expanded(child: previewPane),
                                ],
                              );
                            }

                            return Column(
                              children: [
                                editorPane,
                                const SizedBox(height: AppConstants.spaceSm),
                                previewPane,
                              ],
                            );
                          },
                        ),
                      const SizedBox(height: AppConstants.spaceMd),

                      // Optional Attachments Card
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Attachments (${_attachments.length})',
                                  style: context.textTheme.titleSmall,
                                ),
                                AppButton(
                                  label: 'Attach File',
                                  icon: Icons.attach_file_rounded,
                                  variant: AppButtonVariant.secondary,
                                  isCompact: true,
                                  onPressed: _attachFiles,
                                ),
                              ],
                            ),
                            if (_attachments.isEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Attach diagrams, API schemas, or reference documents.',
                                style: context.textTheme.bodySmall,
                              ),
                            ] else ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _attachments
                                    .map(
                                      (att) => TechnologyChip(
                                        label:
                                            '${att.fileName} (${AppFormatUtils.formatFileSize(att.fileSizeBytes)})',
                                        onDeleted: () async {
                                          await ref
                                              .read(noteActionsProvider)
                                              .removeAttachment(att.id);
                                          setState(() {
                                            _attachments = _attachments
                                                .where((a) => a.id != att.id)
                                                .toList();
                                          });
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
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

class _MarkdownInputBox extends StatelessWidget {
  const _MarkdownInputBox({
    required this.controller,
    required this.isCodeMode,
  });

  final TextEditingController controller;
  final bool isCodeMode;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return TextFormField(
      controller: controller,
      minLines: 14,
      maxLines: 28,
      style: isCodeMode
          ? AppTextStyles.codeStyle(color: colors.textPrimary, fontSize: 13)
          : context.textTheme.bodyLarge,
      decoration: InputDecoration(
        alignLabelWithHint: true,
        hintText: isCodeMode
            ? 'Paste or write your code snippet here...'
            : 'Write Markdown documentation, API specs, or ```code``` blocks...',
      ),
    );
  }
}

class _ToolbarChip extends StatelessWidget {
  const _ToolbarChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: colors.border, width: 1),
        ),
        child: Text(
          label,
          style: AppTextStyles.codeStyle(
            color: colors.textSecondary,
            fontSize: 11.5,
          ),
        ),
      ),
    );
  }
}
