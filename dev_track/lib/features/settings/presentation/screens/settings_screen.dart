import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_colors.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/features/backup/presentation/providers/backup_providers.dart';
import 'package:dev_track/features/calendar/presentation/providers/calendar_providers.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/services/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const List<(String pattern, String label)> _dateFormats = [
    ('MMM d, yyyy', 'Dec 8, 2026'),
    ('dd/MM/yyyy', '08/12/2026'),
    ('MM/dd/yyyy', '12/08/2026'),
    ('yyyy-MM-dd', '2026-12-08'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final notifier = ref.read(appPreferencesProvider.notifier);
    final storageAsync = ref.watch(workspaceStorageInfoProvider);
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceMd,
              AppConstants.spaceXs,
              AppConstants.spaceMd,
              AppConstants.space2xl,
            ),
            children: [
              // 1. Appearance
              Text('Appearance', style: context.textTheme.titleSmall),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Theme Mode', style: context.textTheme.titleMedium),
                    const SizedBox(height: AppConstants.spaceSm),
                    SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_outlined, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('System'),
                          icon: Icon(Icons.brightness_auto_outlined, size: 16),
                        ),
                      ],
                      selected: {prefs.themeMode},
                      onSelectionChanged: (selection) {
                        notifier.setThemeMode(selection.first);
                      },
                    ),
                    const SizedBox(height: AppConstants.spaceLg),
                    Text('Accent Color', style: context.textTheme.titleMedium),
                    const SizedBox(height: AppConstants.spaceSm),
                    Wrap(
                      spacing: AppConstants.spaceSm,
                      runSpacing: AppConstants.spaceSm,
                      children: AppPalette.accentOptions.map((option) {
                        final selected = prefs.accentId == option.id;
                        return InkWell(
                          onTap: () => notifier.setAccentId(option.id),
                          borderRadius:
                              BorderRadius.circular(AppConstants.radiusMd),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? option.color.withValues(alpha: 0.14)
                                  : colors.surfaceElevated,
                              borderRadius:
                                  BorderRadius.circular(AppConstants.radiusMd),
                              border: Border.all(
                                color: selected ? option.color : colors.border,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: option.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  option.name,
                                  style:
                                      context.textTheme.labelMedium?.copyWith(
                                    color: selected
                                        ? colors.textPrimary
                                        : colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 2. Date, Time & Sorting Preferences
              Text(
                'Formatting & Workspace Defaults',
                style: context.textTheme.titleSmall,
              ),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _dateFormats
                              .any((f) => f.$1 == prefs.dateFormat)
                          ? prefs.dateFormat
                          : _dateFormats.first.$1,
                      decoration: InputDecoration(
                        labelText: 'Date Format',
                        helperText:
                            'Preview: ${AppDateUtils.formatDate(DateTime.now(), pattern: prefs.dateFormat)}',
                      ),
                      items: _dateFormats
                          .map(
                            (item) => DropdownMenuItem<String>(
                              value: item.$1,
                              child: Text('${item.$1}  (${item.$2})'),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          notifier.setDateFormat(value);
                        }
                      },
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '24-Hour Time Format',
                        style: context.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        prefs.use24HourTime
                            ? 'Example: 14:30'
                            : 'Example: 2:30 PM',
                        style: context.textTheme.bodySmall,
                      ),
                      value: prefs.use24HourTime,
                      onChanged: notifier.setUse24HourTime,
                    ),
                    Divider(color: colors.border),
                    const SizedBox(height: AppConstants.spaceSm),
                    DropdownButtonFormField<String>(
                      initialValue: ProjectSortOption.values
                              .any((s) => s.value == prefs.defaultProjectSort)
                          ? prefs.defaultProjectSort
                          : ProjectSortOption.updatedDesc.value,
                      decoration: const InputDecoration(
                        labelText: 'Default Project Sorting',
                      ),
                      items: ProjectSortOption.values
                          .map(
                            (opt) => DropdownMenuItem<String>(
                              value: opt.value,
                              child: Text(opt.label),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          notifier.setDefaultProjectSort(value);
                          ref
                              .read(projectFilterProvider.notifier)
                              .setSort(ProjectSortOption.fromValue(value));
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 3. Notifications
              Text('Notifications & Reminders', style: context.textTheme.titleSmall),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Deadline & Milestone Reminders',
                    style: context.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Notify locally when tasks, milestones, or project targets are due.',
                    style: context.textTheme.bodySmall,
                  ),
                  value: prefs.notificationsEnabled,
                  onChanged: (enabled) async {
                    await notifier.setNotificationsEnabled(enabled);
                    final notif = ref.read(notificationServiceProvider);
                    if (enabled) {
                      await notif.requestPermissions();
                      final events = await ref
                          .read(calendarRepositoryProvider)
                          .getAllCalendarEvents();
                      await notif.syncDueReminders(
                        enabled: true,
                        events: events,
                      );
                    } else {
                      await notif.cancelAll();
                    }
                  },
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 4. Backup, Restore & Export Data
              Text(
                'Data Management & Portability',
                style: context.textTheme.titleSmall,
              ),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Backup, Restore & Export',
                                style: context.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Full ZIP workspace backups, validated restore, JSON/CSV exports, and PDF reports.',
                                style: context.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AppButton(
                          label: 'Open Manager',
                          icon: Icons.arrow_forward_rounded,
                          isCompact: true,
                          onPressed: () => context.push('/backup'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    Divider(color: colors.border),
                    const SizedBox(height: AppConstants.spaceSm),
                    storageAsync.when(
                      loading: () => Text(
                        'Calculating local storage...',
                        style: context.textTheme.bodySmall,
                      ),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (storage) => Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Local Storage Used',
                            style: context.textTheme.bodySmall,
                          ),
                          Text(
                            '${AppFormatUtils.formatFileSize(storage.totalStorageBytes)} (${storage.totalWorkItems} records)',
                            style: AppTextStyles.codeStyle(
                              color: colors.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // 5. About DevTrack
              Text('About', style: context.textTheme.titleSmall),
              const SizedBox(height: AppConstants.spaceXs),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: context.textTheme.titleLarge,
                        ),
                        Text(
                          'v${AppConstants.appVersion}',
                          style: AppTextStyles.codeStyle(color: colors.accent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppConstants.appTagline,
                      style: context.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Offline-first personal software engineering workspace • SQLite Schema v${AppConstants.databaseSchemaVersion}',
                      style: context.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
