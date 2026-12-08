import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/core/widgets/status_badge.dart';
import 'package:dev_track/features/calendar/domain/entities/calendar_event_entity.dart';
import 'package:dev_track/features/calendar/presentation/providers/calendar_providers.dart';
import 'package:dev_track/services/notification_service.dart';

class CalendarScreen extends ConsumerWidget {
  const CalendarScreen({super.key});

  String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  BadgeTone _eventTone(CalendarEventEntity e) {
    if (e.isCompleted) return BadgeTone.success;
    if (e.isOverdue) return BadgeTone.danger;
    return switch (e.kind) {
      CalendarEventKind.milestoneTarget => BadgeTone.accent,
      CalendarEventKind.projectTarget => BadgeTone.info,
      CalendarEventKind.featureDeadline => BadgeTone.info,
      CalendarEventKind.taskDeadline => BadgeTone.warning,
      CalendarEventKind.developerLog => BadgeTone.success,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final prefs = ref.watch(appPreferencesProvider);
    final prefsNotifier = ref.read(appPreferencesProvider.notifier);
    final calState = ref.watch(calendarStateProvider);
    final calNotifier = ref.read(calendarStateProvider.notifier);
    final eventsAsync = ref.watch(allCalendarEventsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule & Reminders'),
        actions: [
          IconButton(
            tooltip: 'Jump to Today',
            icon: const Icon(Icons.today_rounded),
            onPressed: () => calNotifier.selectDate(DateTime.now()),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: eventsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: AppEmptyState(
            icon: Icons.error_outline_rounded,
            title: 'Error Loading Calendar',
            subtitle: err.toString(),
          ),
        ),
        data: (rawEvents) {
          final events = calState.kindFilter == null
              ? rawEvents
              : rawEvents
                  .where((e) => e.kind == calState.kindFilter)
                  .toList();

          final eventsByDay = <String, List<CalendarEventEntity>>{};
          for (final ev in events) {
            final key = _dayKey(ev.date);
            eventsByDay.putIfAbsent(key, () => []).add(ev);
          }

          final selectedDayEvents =
              eventsByDay[_dayKey(calState.selectedDate)] ?? const [];

          return Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: AppConstants.maxContentWidth),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppConstants.spaceMd,
                  AppConstants.spaceXs,
                  AppConstants.spaceMd,
                  AppConstants.space2xl,
                ),
                children: [
                  // Reminder Toggle Banner
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spaceMd,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          prefs.notificationsEnabled
                              ? Icons.notifications_active_outlined
                              : Icons.notifications_off_outlined,
                          size: 19,
                          color: prefs.notificationsEnabled
                              ? colors.accent
                              : colors.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Deadline Reminders',
                                style: context.textTheme.titleSmall,
                              ),
                              Text(
                                prefs.notificationsEnabled
                                    ? 'Local alerts enabled for tasks, milestones & targets'
                                    : 'Local deadline reminders are muted',
                                style: context.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: prefs.notificationsEnabled,
                          onChanged: (enabled) async {
                            await prefsNotifier.setNotificationsEnabled(enabled);
                            final notif =
                                ref.read(notificationServiceProvider);
                            if (enabled) {
                              await notif.requestPermissions();
                              await notif.syncDueReminders(
                                enabled: true,
                                events: rawEvents,
                              );
                            } else {
                              await notif.cancelAll();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),

                  // View Mode Switcher & Kind Filter Strip
                  Row(
                    children: [
                      SegmentedButton<CalendarViewMode>(
                        showSelectedIcon: false,
                        segments: CalendarViewMode.values
                            .map(
                              (m) => ButtonSegment(
                                value: m,
                                label: Text(m.label),
                              ),
                            )
                            .toList(),
                        selected: {calState.viewMode},
                        onSelectionChanged: (sel) =>
                            calNotifier.setViewMode(sel.first),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _CalFilterChip(
                                label: 'All',
                                selected: calState.kindFilter == null,
                                onTap: () => calNotifier.setKindFilter(null),
                              ),
                              const SizedBox(width: 6),
                              for (final kind in CalendarEventKind.values) ...[
                                _CalFilterChip(
                                  label: kind.label,
                                  selected: calState.kindFilter == kind,
                                  onTap: () => calNotifier.setKindFilter(
                                    calState.kindFilter == kind ? null : kind,
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm),

                  // Calendar View Body (Month / Week / Day)
                  if (calState.viewMode == CalendarViewMode.month)
                    _MonthCalendarCard(
                      focusedMonth: calState.focusedMonth,
                      selectedDate: calState.selectedDate,
                      eventsByDay: eventsByDay,
                      onSelectDate: calNotifier.selectDate,
                      onChangeMonth: calNotifier.setFocusedMonth,
                    )
                  else if (calState.viewMode == CalendarViewMode.week)
                    _WeekCalendarCard(
                      selectedDate: calState.selectedDate,
                      eventsByDay: eventsByDay,
                      onSelectDate: calNotifier.selectDate,
                    )
                  else
                    _DayNavigatorCard(
                      selectedDate: calState.selectedDate,
                      dateFormat: prefs.dateFormat,
                      onSelectDate: calNotifier.selectDate,
                    ),

                  const SizedBox(height: AppConstants.spaceMd),

                  // Selected Date Events List
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Schedule for ${AppDateUtils.formatDate(calState.selectedDate, pattern: prefs.dateFormat)}',
                        style: context.textTheme.titleSmall,
                      ),
                      if (_isSameDay(calState.selectedDate, DateTime.now()))
                        const StatusBadge(
                          label: 'Today',
                          tone: BadgeTone.accent,
                          showDot: false,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  if (selectedDayEvents.isEmpty)
                    AppEmptyState(
                      icon: Icons.event_available_outlined,
                      title: 'No Scheduled Items',
                      subtitle:
                          'No task deadlines, feature due dates, milestones, project targets, or dev logs fall on ${AppDateUtils.formatDate(calState.selectedDate, pattern: prefs.dateFormat)}.',
                    )
                  else
                    for (int i = 0; i < selectedDayEvents.length; i++) ...[
                      AppCard(
                        onTap: () => context
                            .push('/projects/${selectedDayEvents[i].projectId}'),
                        padding: const EdgeInsets.all(AppConstants.spaceSm),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedDayEvents[i].title,
                                    style: context.textTheme.titleSmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${selectedDayEvents[i].projectName} • ${selectedDayEvents[i].subtitle ?? selectedDayEvents[i].kind.label}',
                                    style: context.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge(
                              label: selectedDayEvents[i].isOverdue
                                  ? 'Overdue'
                                  : selectedDayEvents[i].kind.label,
                              tone: _eventTone(selectedDayEvents[i]),
                            ),
                          ],
                        ),
                      ),
                      if (i < selectedDayEvents.length - 1)
                        const SizedBox(height: AppConstants.spaceXs),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MonthCalendarCard extends StatelessWidget {
  const _MonthCalendarCard({
    required this.focusedMonth,
    required this.selectedDate,
    required this.eventsByDay,
    required this.onSelectDate,
    required this.onChangeMonth,
  });

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final Map<String, List<CalendarEventEntity>> eventsByDay;
  final ValueChanged<DateTime> onSelectDate;
  final ValueChanged<DateTime> onChangeMonth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final firstDay = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth) / 7).ceil() * 7;

    return AppCard(
      padding: const EdgeInsets.all(AppConstants.spaceSm),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous Month',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => onChangeMonth(
                  DateTime(focusedMonth.year, focusedMonth.month - 1, 1),
                ),
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(focusedMonth),
                  style: context.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Next Month',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () => onChangeMonth(
                  DateTime(focusedMonth.year, focusedMonth.month + 1, 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 4,
              mainAxisExtent: 46,
            ),
            itemCount: totalCells,
            itemBuilder: (context, index) {
              final day = index - leadingBlanks + 1;
              if (day < 1 || day > daysInMonth) return const SizedBox.shrink();

              final date = DateTime(focusedMonth.year, focusedMonth.month, day);
              final key = '${date.year}-${date.month}-${date.day}';
              final dayEvents = eventsByDay[key] ?? const [];
              final hasOverdue = dayEvents.any((e) => e.isOverdue);
              final isSelected = date.year == selectedDate.year &&
                  date.month == selectedDate.month &&
                  date.day == selectedDate.day;

              return InkWell(
                onTap: () => onSelectDate(date),
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.accentSoft
                        : (dayEvents.isNotEmpty
                            ? colors.surfaceElevated
                            : Colors.transparent),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    border: Border.all(
                      color: isSelected
                          ? colors.accent
                          : (hasOverdue ? colors.danger : colors.border),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$day',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: isSelected
                              ? colors.accent
                              : colors.textPrimary,
                          fontWeight: isSelected || dayEvents.isNotEmpty
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      if (dayEvents.isNotEmpty)
                        Text(
                          '${dayEvents.length} item${dayEvents.length > 1 ? 's' : ''}',
                          style: AppTextStyles.codeStyle(
                            color: hasOverdue ? colors.danger : colors.accent,
                            fontSize: 9,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeekCalendarCard extends StatelessWidget {
  const _WeekCalendarCard({
    required this.selectedDate,
    required this.eventsByDay,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final Map<String, List<CalendarEventEntity>> eventsByDay;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final weekStart =
        selectedDate.subtract(Duration(days: selectedDate.weekday - 1));

    return AppCard(
      padding: const EdgeInsets.all(AppConstants.spaceSm),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous Week',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () => onSelectDate(
                  selectedDate.subtract(const Duration(days: 7)),
                ),
              ),
              Expanded(
                child: Text(
                  'Week of ${DateFormat('MMM d, yyyy').format(weekStart)}',
                  style: context.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: 'Next Week',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () =>
                    onSelectDate(selectedDate.add(const Duration(days: 7))),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(7, (i) {
              final dayDate = weekStart.add(Duration(days: i));
              final key = '${dayDate.year}-${dayDate.month}-${dayDate.day}';
              final count = (eventsByDay[key] ?? const []).length;
              final isSelected = dayDate.year == selectedDate.year &&
                  dayDate.month == selectedDate.month &&
                  dayDate.day == selectedDate.day;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    onTap: () => onSelectDate(dayDate),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.accentSoft
                            : colors.surfaceElevated,
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusSm),
                        border: Border.all(
                          color: isSelected ? colors.accent : colors.border,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateFormat('E').format(dayDate),
                            style: context.textTheme.labelSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${dayDate.day}',
                            style: context.textTheme.titleSmall?.copyWith(
                              color: isSelected
                                  ? colors.accent
                                  : colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$count',
                            style: AppTextStyles.codeStyle(
                              color:
                                  count > 0 ? colors.accent : colors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _DayNavigatorCard extends StatelessWidget {
  const _DayNavigatorCard({
    required this.selectedDate,
    required this.dateFormat,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final String dateFormat;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          AppButton(
            label: 'Prev Day',
            icon: Icons.chevron_left_rounded,
            variant: AppButtonVariant.ghost,
            isCompact: true,
            onPressed: () =>
                onSelectDate(selectedDate.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: Text(
              AppDateUtils.formatDate(selectedDate, pattern: dateFormat),
              style: context.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
          ),
          AppButton(
            label: 'Next Day',
            icon: Icons.chevron_right_rounded,
            variant: AppButtonVariant.ghost,
            isCompact: true,
            onPressed: () =>
                onSelectDate(selectedDate.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }
}

class _CalFilterChip extends StatelessWidget {
  const _CalFilterChip({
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
