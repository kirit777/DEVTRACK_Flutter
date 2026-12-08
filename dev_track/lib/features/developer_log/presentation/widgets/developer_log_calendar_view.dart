import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_text_styles.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';
import 'package:dev_track/core/utils/format_utils.dart';
import 'package:dev_track/core/widgets/app_button.dart';
import 'package:dev_track/core/widgets/app_card.dart';
import 'package:dev_track/core/widgets/app_empty_state.dart';
import 'package:dev_track/features/developer_log/domain/entities/developer_log_entity.dart';
import 'package:dev_track/features/developer_log/presentation/widgets/developer_log_card.dart';

class DeveloperLogCalendarView extends StatefulWidget {
  const DeveloperLogCalendarView({
    super.key,
    required this.logs,
    required this.dateFormat,
    required this.onEditLog,
    required this.onDeleteLog,
    required this.onCreateForDate,
  });

  final List<DeveloperLogEntity> logs;
  final String dateFormat;
  final ValueChanged<DeveloperLogEntity> onEditLog;
  final ValueChanged<DeveloperLogEntity> onDeleteLog;
  final ValueChanged<DateTime> onCreateForDate;

  @override
  State<DeveloperLogCalendarView> createState() =>
      _DeveloperLogCalendarViewState();
}

class _DeveloperLogCalendarViewState extends State<DeveloperLogCalendarView> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final minutesByDay = <String, int>{};
    final countByDay = <String, int>{};
    for (final log in widget.logs) {
      final key = _dateKey(log.logDate);
      minutesByDay[key] = (minutesByDay[key] ?? 0) + log.timeSpentMinutes;
      countByDay[key] = (countByDay[key] ?? 0) + 1;
    }

    final firstDayOfMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    // Monday = 1 .. Sunday = 7 -> leading empty cells = weekday - 1
    final leadingBlanks = firstDayOfMonth.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth) / 7).ceil() * 7;

    final selectedLogs = widget.logs.where((log) {
      return log.logDate.year == _selectedDate.year &&
          log.logDate.month == _selectedDate.month &&
          log.logDate.day == _selectedDate.day;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceMd,
        AppConstants.spaceXs,
        AppConstants.spaceMd,
        AppConstants.space2xl,
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.all(AppConstants.spaceSm),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous Month',
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () {
                      setState(() {
                        _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month - 1,
                          1,
                        );
                      });
                    },
                  ),
                  Expanded(
                    child: Text(
                      DateFormat('MMMM yyyy').format(_focusedMonth),
                      style: context.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next Month',
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () {
                      setState(() {
                        _focusedMonth = DateTime(
                          _focusedMonth.year,
                          _focusedMonth.month + 1,
                          1,
                        );
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                    .map(
                      (day) => Expanded(
                        child: Center(
                          child: Text(
                            day,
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
                  final dayNumber = index - leadingBlanks + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const SizedBox.shrink();
                  }

                  final cellDate = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month,
                    dayNumber,
                  );
                  final key = _dateKey(cellDate);
                  final loggedCount = countByDay[key] ?? 0;
                  final loggedMins = minutesByDay[key] ?? 0;
                  final isSelected = cellDate.year == _selectedDate.year &&
                      cellDate.month == _selectedDate.month &&
                      cellDate.day == _selectedDate.day;

                  return InkWell(
                    onTap: () => setState(() => _selectedDate = cellDate),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? colors.accentSoft
                            : (loggedCount > 0
                                ? colors.surfaceElevated
                                : Colors.transparent),
                        borderRadius:
                            BorderRadius.circular(AppConstants.radiusSm),
                        border: Border.all(
                          color: isSelected
                              ? colors.accent
                              : (loggedCount > 0
                                  ? colors.borderStrong
                                  : colors.border),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNumber',
                            style: context.textTheme.labelMedium?.copyWith(
                              color: isSelected
                                  ? colors.accent
                                  : colors.textPrimary,
                              fontWeight: isSelected || loggedCount > 0
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          if (loggedCount > 0)
                            Text(
                              AppFormatUtils.formatDurationMinutes(loggedMins),
                              style: AppTextStyles.codeStyle(
                                color: colors.success,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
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
        ),
        const SizedBox(height: AppConstants.spaceMd),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Logs for ${AppDateUtils.formatDate(_selectedDate, pattern: widget.dateFormat)}',
              style: context.textTheme.titleSmall,
            ),
            AppButton(
              label: 'Log Day',
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              isCompact: true,
              onPressed: () => widget.onCreateForDate(_selectedDate),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spaceXs),
        if (selectedLogs.isEmpty)
          AppEmptyState(
            icon: Icons.history_edu_outlined,
            title: 'No Logs on This Date',
            subtitle:
                'Record what you built, debugged, or planned on ${AppDateUtils.formatDate(_selectedDate, pattern: widget.dateFormat)}.',
            actionLabel: 'Add Developer Log',
            actionIcon: Icons.add_rounded,
            onAction: () => widget.onCreateForDate(_selectedDate),
          )
        else
          for (int i = 0; i < selectedLogs.length; i++) ...[
            DeveloperLogCard(
              log: selectedLogs[i],
              dateFormat: widget.dateFormat,
              onTap: () => widget.onEditLog(selectedLogs[i]),
              onDelete: () => widget.onDeleteLog(selectedLogs[i]),
            ),
            if (i < selectedLogs.length - 1)
              const SizedBox(height: AppConstants.spaceSm),
          ],
      ],
    );
  }
}
