import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/notes/domain/entities/note_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.onTap,
    required this.onTogglePin,
    required this.onDelete,
  });

  final NoteEntity note;
  final VoidCallback onTap;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  BadgeTone _categoryTone(NoteCategory category) {
    return switch (category) {
      NoteCategory.codeSnippets => BadgeTone.accent,
      NoteCategory.apiDocs => BadgeTone.info,
      NoteCategory.decisions => BadgeTone.warning,
      NoteCategory.troubleshooting => BadgeTone.danger,
      _ => BadgeTone.neutral,
    };
  }

  String _previewSnippet(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'```[\s\S]*?```'), '[Code Snippet]')
        .replaceAll(RegExp(r'[#>*`_]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final preview = _previewSnippet(note.content);

    return AppCard(
      onTap: onTap,
      borderColor: note.isPinned ? colors.accent.withValues(alpha: 0.45) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (note.isPinned) ...[
                          Icon(
                            Icons.push_pin_rounded,
                            size: 14,
                            color: colors.accent,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            note.title,
                            style: context.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusBadge(
                          label: note.category.label,
                          tone: _categoryTone(note.category),
                          showDot: false,
                        ),
                        if (note.codeLanguage != null &&
                            note.codeLanguage!.isNotEmpty)
                          TechnologyChip(label: note.codeLanguage!),
                        if (note.featureTitle != null)
                          TechnologyChip(label: note.featureTitle!),
                        if (note.attachments.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.attach_file_rounded,
                                size: 13,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${note.attachments.length}',
                                style: AppTextStyles.codeStyle(
                                  color: colors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: note.isPinned ? 'Unpin note' : 'Pin note',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
                icon: Icon(
                  note.isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  size: 17,
                  color: note.isPinned ? colors.accent : colors.textMuted,
                ),
                onPressed: onTogglePin,
              ),
              PopupMenuButton<String>(
                tooltip: 'Note actions',
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                onSelected: (value) {
                  if (value == 'copy') {
                    Clipboard.setData(ClipboardData(text: note.content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Note content copied to clipboard.'),
                      ),
                    );
                  } else if (value == 'pin') {
                    onTogglePin();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem<String>(
                    value: 'pin',
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        note.isPinned
                            ? Icons.push_pin_outlined
                            : Icons.push_pin_rounded,
                        size: 17,
                      ),
                      title: Text(note.isPinned ? 'Unpin Note' : 'Pin to Top'),
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'copy',
                    child: ListTile(
                      dense: true,
                      leading: Icon(Icons.copy_rounded, size: 17),
                      title: Text('Copy Content'),
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: Colors.redAccent,
                      ),
                      title: Text(
                        'Delete Note',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (preview.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              preview,
              style: context.textTheme.bodyMedium?.copyWith(fontSize: 13),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (note.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: note.tags
                  .map((tag) => TechnologyChip(label: '#$tag'))
                  .toList(),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Updated ${AppDateUtils.formatRelative(note.updatedAt)}',
            style: context.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
