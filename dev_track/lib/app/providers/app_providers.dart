import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/database/app_database.dart';
import 'package:dev_track/core/theme/app_colors.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  );
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final uuidProvider = Provider<Uuid>((ref) => const Uuid());

@immutable
class AppPreferencesState {
  const AppPreferencesState({
    required this.themeMode,
    required this.accentId,
    required this.dateFormat,
    required this.use24HourTime,
    required this.notificationsEnabled,
    required this.defaultProjectSort,
  });

  final ThemeMode themeMode;
  final String accentId;
  final String dateFormat;
  final bool use24HourTime;
  final bool notificationsEnabled;
  final String defaultProjectSort;

  Color get accentColor => AppPalette.accentFromId(accentId);

  AppPreferencesState copyWith({
    ThemeMode? themeMode,
    String? accentId,
    String? dateFormat,
    bool? use24HourTime,
    bool? notificationsEnabled,
    String? defaultProjectSort,
  }) {
    return AppPreferencesState(
      themeMode: themeMode ?? this.themeMode,
      accentId: accentId ?? this.accentId,
      dateFormat: dateFormat ?? this.dateFormat,
      use24HourTime: use24HourTime ?? this.use24HourTime,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      defaultProjectSort: defaultProjectSort ?? this.defaultProjectSort,
    );
  }
}

class AppPreferencesNotifier extends StateNotifier<AppPreferencesState> {
  AppPreferencesNotifier(this._prefs) : super(_loadFromPrefs(_prefs));

  final SharedPreferences _prefs;

  static AppPreferencesState _loadFromPrefs(SharedPreferences prefs) {
    final rawTheme = prefs.getString(AppConstants.prefThemeMode) ?? 'dark';
    final themeMode = switch (rawTheme) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };

    return AppPreferencesState(
      themeMode: themeMode,
      accentId: prefs.getString(AppConstants.prefAccentColor) ?? 'cobalt',
      dateFormat: prefs.getString(AppConstants.prefDateFormat) ?? 'MMM d, yyyy',
      use24HourTime: prefs.getBool(AppConstants.prefUse24HourTime) ?? false,
      notificationsEnabled:
          prefs.getBool(AppConstants.prefNotificationsEnabled) ?? true,
      defaultProjectSort:
          prefs.getString(AppConstants.prefDefaultProjectSort) ?? 'updated_desc',
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final serialized = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    await _prefs.setString(AppConstants.prefThemeMode, serialized);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setAccentId(String accentId) async {
    await _prefs.setString(AppConstants.prefAccentColor, accentId);
    state = state.copyWith(accentId: accentId);
  }

  Future<void> setDateFormat(String format) async {
    await _prefs.setString(AppConstants.prefDateFormat, format);
    state = state.copyWith(dateFormat: format);
  }

  Future<void> setUse24HourTime(bool value) async {
    await _prefs.setBool(AppConstants.prefUse24HourTime, value);
    state = state.copyWith(use24HourTime: value);
  }

  Future<void> setNotificationsEnabled(bool value) async {
    await _prefs.setBool(AppConstants.prefNotificationsEnabled, value);
    state = state.copyWith(notificationsEnabled: value);
  }

  Future<void> setDefaultProjectSort(String sort) async {
    await _prefs.setString(AppConstants.prefDefaultProjectSort, sort);
    state = state.copyWith(defaultProjectSort: sort);
  }
}

final appPreferencesProvider =
    StateNotifierProvider<AppPreferencesNotifier, AppPreferencesState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppPreferencesNotifier(prefs);
});