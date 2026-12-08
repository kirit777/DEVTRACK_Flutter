import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dev_track/app/providers/app_providers.dart';
import 'package:dev_track/app/router/app_router.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';

class DevTrackApp extends ConsumerWidget {
  const DevTrackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final prefs = ref.watch(appPreferencesProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      themeMode: prefs.themeMode,
      theme: AppTheme.light(accentColor: prefs.accentColor),
      darkTheme: AppTheme.dark(accentColor: prefs.accentColor),
      routerConfig: router,
    );
  }
}