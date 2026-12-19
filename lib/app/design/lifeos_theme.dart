import 'package:material_ui/material_ui.dart';

abstract final class LifeOsTheme {
  static final light = _theme(dark: false, amoled: false);
  static final dark = _theme(dark: true, amoled: false);
  static final amoled = _theme(dark: true, amoled: true);

  static ThemeData _theme({required bool dark, required bool amoled}) {
    final brightness = dark ? Brightness.dark : Brightness.light;
    final primary = dark ? const Color(0xFFD6BBFF) : const Color(0xFF4D357E);
    final background = amoled
        ? Colors.black
        : dark
        ? const Color(0xFF15131A)
        : const Color(0xFFFAF9FC);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF4D357E),
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: dark ? const Color(0xFF281842) : Colors.white,
          secondary: dark ? const Color(0xFF82D7C7) : const Color(0xFF156A60),
          onSecondary: dark ? const Color(0xFF00382F) : Colors.white,
          surface: amoled
              ? const Color(0xFF101014)
              : dark
              ? const Color(0xFF201E27)
              : Colors.white,
          surfaceContainer: amoled
              ? const Color(0xFF1A1720)
              : dark
              ? const Color(0xFF302C37)
              : const Color(0xFFF1ECF8),
          onSurface: dark ? const Color(0xFFF5F3F9) : const Color(0xFF202124),
          onSurfaceVariant: dark
              ? const Color(0xFFC6C2D0)
              : const Color(0xFF494852),
          error: dark ? const Color(0xFFFFB3BC) : const Color(0xFFA92535),
          onError: dark ? const Color(0xFF510015) : Colors.white,
          outline: dark ? const Color(0xFF8B849A) : const Color(0xFF726C7C),
        );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(fontSize: 20),
        titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 16),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
  }
}
