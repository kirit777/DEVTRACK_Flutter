import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/features/calendar/data/repositories/calendar_repository.dart';
import 'package:dev_track/features/calendar/domain/entities/calendar_event_entity.dart';
import 'package:dev_track/features/projects/presentation/providers/project_providers.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  return CalendarRepository(ref.watch(appDatabaseProvider));
});

final allCalendarEventsProvider =
    FutureProvider<List<CalendarEventEntity>>((ref) async {
  // Re-fetch when projects or workspace records update
  ref.watch(allProjectsStreamProvider);
  return ref.watch(calendarRepositoryProvider).getAllCalendarEvents();
});

@immutable
class CalendarState {
  const CalendarState({
    required this.focusedMonth,
    required this.selectedDate,
    this.viewMode = CalendarViewMode.month,
    this.kindFilter,
  });

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final CalendarViewMode viewMode;
  final CalendarEventKind? kindFilter;

  CalendarState copyWith({
    DateTime? focusedMonth,
    DateTime? selectedDate,
    CalendarViewMode? viewMode,
    CalendarEventKind? Function()? kindFilter,
  }) {
    return CalendarState(
      focusedMonth: focusedMonth ?? this.focusedMonth,
      selectedDate: selectedDate ?? this.selectedDate,
      viewMode: viewMode ?? this.viewMode,
      kindFilter: kindFilter != null ? kindFilter() : this.kindFilter,
    );
  }
}

class CalendarNotifier extends StateNotifier<CalendarState> {
  CalendarNotifier()
      : super(
          CalendarState(
            focusedMonth: DateTime(DateTime.now().year, DateTime.now().month, 1),
            selectedDate: DateTime(
              DateTime.now().year,
              DateTime.now().month,
              DateTime.now().day,
            ),
          ),
        );

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    state = state.copyWith(
      selectedDate: normalized,
      focusedMonth: DateTime(normalized.year, normalized.month, 1),
    );
  }

  void setFocusedMonth(DateTime month) {
    state = state.copyWith(
      focusedMonth: DateTime(month.year, month.month, 1),
    );
  }

  void setViewMode(CalendarViewMode mode) {
    state = state.copyWith(viewMode: mode);
  }

  void setKindFilter(CalendarEventKind? kind) {
    state = state.copyWith(kindFilter: () => kind);
  }
}

final calendarStateProvider =
    StateNotifierProvider<CalendarNotifier, CalendarState>((ref) {
  return CalendarNotifier();
});
