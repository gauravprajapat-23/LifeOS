import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/domain/repositories.dart';
import 'bootstrap/preferences_provider.dart';
import 'design/lifeos_theme.dart';
import 'localization/lifeos_copy_scope.dart';
import 'navigation/app_router.dart';

class LifeOsApp extends ConsumerWidget {
  const LifeOsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the last saved presentation while data routes show recovery.
    final preferences = ref.watch(appPreferencesProvider).value;
    final themeMode = switch (preferences?.theme) {
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark || ThemePreference.amoled => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp.router(
      title: 'LifeOS',
      debugShowCheckedModeBanner: false,
      theme: LifeOsTheme.light,
      darkTheme: preferences?.theme == ThemePreference.amoled
          ? LifeOsTheme.amoled
          : LifeOsTheme.dark,
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => LifeOsCopyScope(
        preference: preferences?.locale ?? LocalePreference.system,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
