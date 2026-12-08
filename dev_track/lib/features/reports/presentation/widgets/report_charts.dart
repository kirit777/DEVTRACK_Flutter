import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/utils/project_icon_helper.dart';
import 'package:dev_track/features/reports/domain/entities/reports_entities.dart';
import 'package:dev_track/shared/enums/work_item_enums.dart';

class ActivityTrendBarChart extends StatelessWidget {
  const ActivityTrendBarChart({
    super.key,
    required this.points,
    required this.barColor,
  });

  final List<TimeBucketPoint> points;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final maxVal = points.fold<double>(0, (m, p) => math.max(m, p.value));
    final maxY = maxVal < 4 ? 4.0 : (maxVal * 1.25).ceilToDouble();

    return SizedBox(
      height: 190,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          minY: 0,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colors.border,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(enabled: true),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, _) {
                  if (value % 1 != 0) return const SizedBox.shrink();
                  return Text(
                    '${value.toInt()}',
                    style: AppTextStyles.codeStyle(
                      color: colors.textMuted,
                      fontSize: 10.5,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[idx].label,
                      style: AppTextStyles.codeStyle(
                        color: colors.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: List.generate(points.length, (index) {
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: points[index].value,
                  color: barColor,
                  width: 18,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class BugSeverityPieChart extends StatelessWidget {
  const BugSeverityPieChart({
    super.key,
    required this.bugsBySeverity,
  });

  final Map<BugSeverity, int> bugsBySeverity;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final total = bugsBySeverity.values.fold<int>(0, (sum, c) => sum + c);

    if (total == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceLg),
        child: Center(
          child: Text(
            'No bug reports in the selected range.',
            style: context.textTheme.bodySmall,
          ),
        ),
      );
    }

    Color severityColor(BugSeverity sev) {
      return switch (sev) {
        BugSeverity.critical => colors.danger,
        BugSeverity.high => colors.warning,
        BugSeverity.medium => colors.info,
        BugSeverity.low => colors.textMuted,
      };
    }

    final sections = BugSeverity.values
        .where((sev) => (bugsBySeverity[sev] ?? 0) > 0)
        .map((sev) {
      final count = bugsBySeverity[sev] ?? 0;
      return PieChartSectionData(
        value: count.toDouble(),
        color: severityColor(sev),
        title: '$count',
        radius: 40,
        titleStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      );
    }).toList();

    return Row(
      children: [
        SizedBox(
          width: 140,
          height: 140,
          child: PieChart(
            PieChartData(
              sections: sections,
              sectionsSpace: 2,
              centerSpaceRadius: 26,
            ),
          ),
        ),
        const SizedBox(width: AppConstants.spaceMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: BugSeverity.values.map((sev) {
              final count = bugsBySeverity[sev] ?? 0;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: severityColor(sev),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        sev.label,
                        style: context.textTheme.labelMedium,
                      ),
                    ),
                    Text(
                      '$count',
                      style: AppTextStyles.codeStyle(
                        color: colors.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class ProjectTimeBarChart extends StatelessWidget {
  const ProjectTimeBarChart({
    super.key,
    required this.metrics,
  });

  final List<ProjectTimeMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (metrics.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceLg),
        child: Center(
          child: Text(
            'Record Developer Logs to track hours invested per project.',
            style: context.textTheme.bodySmall,
          ),
        ),
      );
    }

    final maxMinutes =
        metrics.fold<int>(0, (m, item) => math.max(m, item.totalMinutes));

    return Column(
      children: metrics.take(6).map((item) {
        final ratio = maxMinutes > 0 ? item.totalMinutes / maxMinutes : 0.0;
        final barColor = ProjectIconHelper.colorFromHex(item.colorHex);

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.projectName,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    AppFormatUtils.formatDurationMinutes(item.totalMinutes),
                    style: AppTextStyles.codeStyle(
                      color: colors.accent,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio.clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: colors.surfaceElevated,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class CompletedTasksLineChart extends StatelessWidget {
  const CompletedTasksLineChart({
    super.key,
    required this.points,
    required this.lineColor,
  });

  final List<TimeBucketPoint> points;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final maxVal = points.fold<double>(0, (m, p) => math.max(m, p.value));
    final maxY = maxVal < 4 ? 4.0 : (maxVal * 1.25).ceilToDouble();

    return SizedBox(
      height: 175,
      child: LineChart(
        LineChartData(
          minY: 0,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colors.border,
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, _) {
                  if (value % 1 != 0) return const SizedBox.shrink();
                  return Text(
                    '${value.toInt()}',
                    style: AppTextStyles.codeStyle(
                      color: colors.textMuted,
                      fontSize: 10.5,
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      points[idx].label,
                      style: AppTextStyles.codeStyle(
                        color: colors.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: List.generate(
                points.length,
                (i) => FlSpot(i.toDouble(), points[i].value),
              ),
              isCurved: true,
              preventCurveOverShooting: true,
              color: lineColor,
              barWidth: 2.5,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: lineColor.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
