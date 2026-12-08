import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_dialog.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/features/releases/domain/entities/release_entity.dart';
import 'package:dev_track/features/releases/presentation/providers/release_providers.dart';
import 'package:dev_track/features/releases/presentation/widgets/release_card.dart';
import 'package:dev_track/features/releases/presentation/widgets/release_form_sheet.dart';

class ProjectReleasesTab extends ConsumerWidget {
  const ProjectReleasesTab({
    super.key,
    required this.projectId,
  });

  final String projectId;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ReleaseEntity release,
  ) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Release',
      message:
          'Delete ${release.formattedVersionLabel}? Associated features and bugs will remain in the project unlinked.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await ref.read(releaseActionsProvider).deleteRelease(release.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Release deleted.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final releasesAsync = ref.watch(projectReleasesStreamProvider(projectId));
    final actions = ref.read(releaseActionsProvider);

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
                    child: Text(
                      'Version History & Releases',
                      style: context.textTheme.titleMedium,
                    ),
                  ),
                  AppButton(
                    label: 'Release',
                    icon: Icons.add_rounded,
                    isCompact: true,
                    onPressed: () => ReleaseFormSheet.show(
                      context,
                      projectId: projectId,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: releasesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: AppEmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Error Loading Releases',
                    subtitle: err.toString(),
                  ),
                ),
                data: (releases) {
                  if (releases.isEmpty) {
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: AppEmptyState(
                        icon: Icons.new_releases_outlined,
                        title: 'No Releases Published Yet',
                        subtitle:
                            'Track semantic versions, build numbers, structured changelogs, and associate completed features and fixed bugs with each release.',
                        actionLabel: 'Create First Release',
                        actionIcon: Icons.add_rounded,
                        onAction: () => ReleaseFormSheet.show(
                          context,
                          projectId: projectId,
                        ),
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
                    itemCount: releases.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppConstants.spaceSm),
                    itemBuilder: (context, index) {
                      final release = releases[index];
                      return ReleaseCard(
                        release: release,
                        dateFormat: prefs.dateFormat,
                        onTap: () => ReleaseFormSheet.show(
                          context,
                          projectId: projectId,
                          existingRelease: release,
                        ),
                        onStatusChanged: (status) =>
                            actions.updateStatus(release.id, status),
                        onDelete: () => _confirmDelete(context, ref, release),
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
