import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';
import 'package:dev_track/features/reports/domain/entities/reports_entities.dart';
import 'package:dev_track/features/reports/presentation/providers/reports_providers.dart';
import 'package:dev_track/features/reports/presentation/widgets/report_charts.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final filter = ref.watch(reportFilterProvider);
    final filterNotifier = ref.read(reportFilterProvider.notifier);
    final projectsAsync = ref.watch(allProjectsStreamProvider);
    final reportAsync = ref.watch(workspaceReportProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceMd,
              AppConstants.spaceXs,
              AppConstants.spaceMd,
              AppConstants.space2xl,
            ),
            children: [
              // Filter Controls (Project + Date Range)
              AppCard(
                padding: const EdgeInsets.all(AppConstants.spaceSm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    projectsAsync.when(
                      data: (projects) {
                        final validId = projects
                                .any((p) => p.project.id == filter.projectId)
                            ? filter.projectId
                            : null;
                        return DropdownButtonFormField<String?>(
                          initialValue: validId,
                          decoration: const InputDecoration(
                            labelText: 'Project Scope',
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All Projects'),
                            ),
                            ...projects.map(
                              (p) => DropdownMenuItem<String?>(
                                value: p.project.id,
                                child: Text(p.project.name),
                              ),
                            ),
                          ],
                          onChanged: filterNotifier.setProjectId,
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    SegmentedButton<ReportDateRange>(
                      showSelectedIcon: false,
                      segments: ReportDateRange.values
                          .map(
                            (r) => ButtonSegment(
                              value: r,
                              label: Text(r.shortLabel),
                            ),
                          )
                          .toList(),
                      selected: {filter.dateRange},
                      onSelectionChanged: (sel) =>
                          filterNotifier.setDateRange(sel.first),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),

              // Report Body
              reportAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => AppEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Analytics Unavailable',
                  subtitle: err.toString(),
                ),
                data: (report) {
                  final proj = report.projectAnalytics;
                  final feat = report.featureAnalytics;
                  final bugs = report.bugAnalytics;
                  final dev = report.developmentAnalytics;

                  final activityPoints = switch (filter.granularity) {
                    ActivityGranularity.daily => dev.dailyActivity,
                    ActivityGranularity.weekly => dev.weeklyActivity,
                    ActivityGranularity.monthly => dev.monthlyActivity,
                  };

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Project Analytics
                      Text(
                        'Project Analytics',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      _MetricGrid(
                        items: [
                          ('Total Projects', '${proj.totalProjects}', colors.accent),
                          ('Active', '${proj.activeProjects}', colors.info),
                          ('Completed', '${proj.completedProjects}', colors.success),
                          ('On Hold', '${proj.onHoldProjects}', colors.warning),
                          (
                            'Avg Progress',
                            AppFormatUtils.formatPercentage(
                              proj.averageProgressPercentage,
                            ),
                            colors.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // 2. Feature Analytics
                      Text(
                        'Feature Analytics',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      _MetricGrid(
                        items: [
                          ('Total Features', '${feat.totalFeatures}', colors.accent),
                          ('Completed', '${feat.completedFeatures}', colors.success),
                          ('In Progress', '${feat.inProgressFeatures}', colors.info),
                          ('Upcoming', '${feat.upcomingFeatures}', colors.warning),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // 3. Bug Analytics + Severity Distribution
                      Text(
                        'Bug Analytics',
                        style: context.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      _MetricGrid(
                        items: [
                          ('Reported', '${bugs.totalReportedBugs}', colors.accent),
                          ('Open', '${bugs.openBugs}', colors.danger),
                          ('Fixed', '${bugs.fixedBugs}', colors.success),
                          ('Reopened', '${bugs.reopenedBugs}', colors.warning),
                          (
                            'Avg Resolution',
                            bugs.formattedAverageResolutionTime,
                            colors.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bugs by Severity',
                              style: context.textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            BugSeverityPieChart(
                              bugsBySeverity: bugs.bugsBySeverity,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // 4. Development Activity Velocity Chart
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Development Activity',
                              style: context.textTheme.titleMedium,
                            ),
                          ),
                          SegmentedButton<ActivityGranularity>(
                            showSelectedIcon: false,
                            segments: ActivityGranularity.values
                                .map(
                                  (g) => ButtonSegment(
                                    value: g,
                                    label: Text(g.label),
                                  ),
                                )
                                .toList(),
                            selected: {filter.granularity},
                            onSelectionChanged: (sel) =>
                                filterNotifier.setGranularity(sel.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spaceXs),
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${filter.granularity.label} Workspace Events',
                              style: context.textTheme.bodySmall,
                            ),
                            const SizedBox(height: AppConstants.spaceSm),
                            ActivityTrendBarChart(
                              points: activityPoints,
                              barColor: colors.accent,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppConstants.spaceLg),

                      // 5. Time Spent Per Project & Completed Tasks Over Time
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 820;
                          final timeCard = AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Time Spent per Project',
                                      style: context.textTheme.titleSmall,
                                    ),
                                    Text(
                                      AppFormatUtils.formatDurationMinutes(
                                        dev.totalLoggedMinutes,
                                      ),
                                      style: AppTextStyles.codeStyle(
                                        color: colors.accent,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppConstants.spaceSm),
                                ProjectTimeBarChart(
                                  metrics: dev.timeSpentPerProject,
                                ),
                              ],
                            ),
                          );

                          final tasksCard = AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Completed Tasks (Last 7 Days)',
                                  style: context.textTheme.titleSmall,
                                ),
                                const SizedBox(height: AppConstants.spaceSm),
                                CompletedTasksLineChart(
                                  points: dev.completedTasksOverTime,
                                  lineColor: colors.success,
                                ),
                              ],
                            ),
                          );

                          if (isWide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: timeCard),
                                const SizedBox(width: AppConstants.spaceMd),
                                Expanded(child: tasksCard),
                              ],
                            );
                          }

                          return Column(
                            children: [
                              timeCard,
                              const SizedBox(height: AppConstants.spaceMd),
                              tasksCard,
                            ],
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});

  final List<(String label, String value, Color accent)> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 760
            ? math.min(items.length, 5)
            : (constraints.maxWidth >= 500 ? 3 : 2);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: AppConstants.spaceXs,
            mainAxisSpacing: AppConstants.spaceXs,
            mainAxisExtent: 74,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) {
            final item = items[index];
            return AppCard(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.$1,
                    style: context.textTheme.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    item.$2,
                    style: AppTextStyles.metricStyle(
                      color: item.$3 == colors.accent
                          ? colors.textPrimary
                          : item.$3,
                      fontSize: 19,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
