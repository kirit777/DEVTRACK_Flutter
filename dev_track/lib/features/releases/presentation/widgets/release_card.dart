import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/core/widgets/technology_chip.dart';
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ReleaseCard extends StatelessWidget {
  const ReleaseCard({
    super.key,
    required this.release,
    required this.dateFormat,
    required this.onTap,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final ReleaseEntity release;
  final String dateFormat;
  final VoidCallback onTap;
  final ValueChanged<ReleaseStatus> onStatusChanged;
  final VoidCallback onDelete;

  BadgeTone _statusTone(ReleaseStatus status) {
    return switch (status) {
      ReleaseStatus.draft => BadgeTone.neutral,
      ReleaseStatus.beta => BadgeTone.warning,
      ReleaseStatus.released => BadgeTone.success,
      ReleaseStatus.deprecated => BadgeTone.danger,
    };
  }

  String _compileChangelogMarkdown() {
    final buf = StringBuffer()
      ..writeln('## ${release.formattedVersionLabel} — ${release.title}');
    if (release.newFeatures.isNotEmpty) {
      buf
        ..writeln('\n### New Features')
        ..writeln(release.newFeatures);
    }
    if (release.bugFixes.isNotEmpty) {
      buf
        ..writeln('\n### Bug Fixes')
        ..writeln(release.bugFixes);
    }
    if (release.improvements.isNotEmpty) {
      buf
        ..writeln('\n### Improvements')
        ..writeln(release.improvements);
    }
    if (release.breakingChanges.isNotEmpty) {
      buf
        ..writeln('\n### Breaking Changes')
        ..writeln(release.breakingChanges);
    }
    if (release.releaseNotes.isNotEmpty) {
      buf
        ..writeln('\n### Release Notes')
        ..writeln(release.releaseNotes);
    }
    return buf.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.accentSoft,
                  borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  border: Border.all(
                    color: colors.accent.withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Text(
                  release.formattedVersionLabel,
                  style: AppTextStyles.codeStyle(
                    color: colors.accent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      release.title,
                      style: context.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      release.releaseDate != null
                          ? 'Release Date: ${AppDateUtils.formatDate(release.releaseDate, pattern: dateFormat)}'
                          : 'Release Date: Unscheduled',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: release.status.label,
                tone: _statusTone(release.status),
              ),
              PopupMenuButton<String>(
                tooltip: 'Release actions',
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  size: 18,
                  color: colors.textSecondary,
                ),
                onSelected: (value) {
                  if (value == 'copy') {
                    Clipboard.setData(
                      ClipboardData(text: _compileChangelogMarkdown()),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Release changelog copied to clipboard.'),
                      ),
                    );
                  } else if (value == 'delete') {
                    onDelete();
                  } else {
                    onStatusChanged(ReleaseStatus.fromValue(value));
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                    value: 'copy',
                    child: Row(
                      children: [
                        Icon(Icons.copy_rounded, size: 15),
                        SizedBox(width: 8),
                        Text('Copy Changelog Markdown'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  for (final s in ReleaseStatus.values)
                    PopupMenuItem<String>(
                      value: s.value,
                      child: Row(
                        children: [
                          Icon(
                            s == release.status
                                ? Icons.check_rounded
                                : Icons.circle_outlined,
                            size: 15,
                            color: s == release.status
                                ? colors.accent
                                : colors.textMuted,
                          ),
                          const SizedBox(width: 8),
                          Text('Mark ${s.label}'),
                        ],
                      ),
                    ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                          color: Colors.redAccent,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Delete Release',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (release.newFeatures.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            _ChangelogBlock(
              title: 'New Features',
              content: release.newFeatures,
              accentColor: colors.success,
            ),
          ],
          if (release.bugFixes.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            _ChangelogBlock(
              title: 'Bug Fixes',
              content: release.bugFixes,
              accentColor: colors.info,
            ),
          ],
          if (release.improvements.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            _ChangelogBlock(
              title: 'Improvements',
              content: release.improvements,
              accentColor: colors.accent,
            ),
          ],
          if (release.breakingChanges.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            _ChangelogBlock(
              title: 'Breaking Changes',
              content: release.breakingChanges,
              accentColor: colors.danger,
            ),
          ],
          if (release.releaseNotes.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              release.releaseNotes,
              style: context.textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
          ],
          if (release.associatedFeatureTitles.isNotEmpty ||
              release.associatedBugTitles.isNotEmpty) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Divider(color: colors.border),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final fTitle in release.associatedFeatureTitles)
                  TechnologyChip(label: 'Feat: $fTitle'),
                for (final bTitle in release.associatedBugTitles)
                  TechnologyChip(label: 'Fix: $bTitle'),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ChangelogBlock extends StatelessWidget {
  const _ChangelogBlock({
    required this.title,
    required this.content,
    required this.accentColor,
  });

  final String title;
  final String content;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.textTheme.labelSmall?.copyWith(
              color: accentColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            content,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colors.textPrimary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
