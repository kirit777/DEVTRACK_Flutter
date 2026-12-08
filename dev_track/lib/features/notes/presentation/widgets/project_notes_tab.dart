import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/app_search_field.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/features/notes/presentation/providers/note_providers.dart';
import 'package:dev_track/features/notes/presentation/widgets/note_card.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ProjectNotesTab extends ConsumerWidget {
  const ProjectNotesTab({
    super.key,
    required this.projectId,
  });

  final String projectId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    NoteEntity note,
  ) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Note',
      message: 'Delete "${note.title}" permanently?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(noteActionsProvider).deleteNote(note.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Note deleted.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(noteFilterProvider(projectId));
    final filterNotifier = ref.read(noteFilterProvider(projectId).notifier);
    final notesAsync = ref.watch(filteredProjectNotesProvider(projectId));
    final actions = ref.read(noteActionsProvider);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spaceMd,
                AppConstants.spaceMd,
                AppConstants.spaceMd,
                AppConstants.spaceXs,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AppSearchField(
                      hintText: 'Search notes, tags, snippets...',
                      onChanged: filterNotifier.setSearchQuery,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    label: 'Note',
                    icon: Icons.add_rounded,
                    isCompact: true,
                    onPressed: () =>
                        context.push('/notes/new?projectId=$projectId'),
                  ),
                ],
              ),
            ),

            // Category & Pinned Filter Strip
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spaceMd,
                ),
                children: [
                  _NoteFilterPill(
                    label: 'All Notes',
                    selected: filter.category == null && !filter.pinnedOnly,
                    onTap: () => filterNotifier.resetFilters(),
                  ),
                  const SizedBox(width: 6),
                  _NoteFilterPill(
                    label: 'Pinned',
                    selected: filter.pinnedOnly,
                    onTap: () =>
                        filterNotifier.setPinnedOnly(!filter.pinnedOnly),
                  ),
                  const SizedBox(width: 6),
                  for (final cat in NoteCategory.values) ...[
                    _NoteFilterPill(
                      label: cat.label,
                      selected: filter.category == cat,
                      onTap: () => filterNotifier.setCategory(
                        filter.category == cat ? null : cat,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceXs),

            // Notes List
            Expanded(
              child: notesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Error Loading Notes',
                    subtitle: err.toString(),
                  ),
                ),
                data: (notes) {
                  if (notes.isEmpty) {
                    final hasFilters = filter.searchQuery.isNotEmpty ||
                        filter.category != null ||
                        filter.pinnedOnly;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.description_outlined,
                        title: hasFilters
                            ? 'No Matching Notes'
                            : 'No Technical Notes Yet',
                        subtitle: hasFilters
                            ? 'Reset your search or category filters to view all notes.'
                            : 'Document architecture decisions, API endpoints, troubleshooting guides, and reusable syntax-highlighted code snippets.',
                        actionLabel:
                            hasFilters ? 'Clear Filters' : 'Create First Note',
                        actionIcon: hasFilters
                            ? Icons.refresh_rounded
                            : Icons.add_rounded,
                        onAction: () {
                          if (hasFilters) {
                            filterNotifier.resetFilters();
                          } else {
                            context.push('/notes/new?projectId=$projectId');
                          }
                        },
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceXs,
                      AppConstants.spaceMd,
                      AppConstants.space2xl,
                    ),
                    itemCount: notes.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppConstants.spaceSm),
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return NoteCard(
                        note: note,
                        onTap: () => context.push('/notes/${note.id}'),
                        onTogglePin: () => actions.togglePin(note.id),
                        onDelete: () => _confirmDelete(context, ref, note),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteFilterPill extends StatelessWidget {
  const _NoteFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? colors.accentSoft : colors.surface,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: selected ? colors.accent : colors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: selected ? colors.accent : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
