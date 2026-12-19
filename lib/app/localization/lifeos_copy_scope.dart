import 'package:flutter/widgets.dart';

import '../../core/domain/repositories.dart';

/// Chooses the language for LifeOS-owned shell text. This is intentionally
/// independent of Flutter's Material localizations and native dialog text.
class LifeOsCopyScope extends StatefulWidget {
  const LifeOsCopyScope({
    super.key,
    required this.preference,
    required this.child,
  });

  final LocalePreference preference;
  final Widget child;

  static bool usesHindi(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_CopyLanguage>()?.usesHindi ??
      deviceUsesHindi(context);

  /// Allows Setup's draft System option to preview the device language even
  /// while the persisted application language is explicitly set.
  static bool deviceUsesHindi(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_CopyLanguage>()
          ?.deviceHindi ??
      (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'hi');

  @override
  State<LifeOsCopyScope> createState() => _LifeOsCopyScopeState();
}

class _LifeOsCopyScopeState extends State<LifeOsCopyScope>
    with WidgetsBindingObserver {
  bool _deviceHindi = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _deviceHindi =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'hi';
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    final selected = locales != null && locales.isNotEmpty
        ? locales.first
        : WidgetsBinding.instance.platformDispatcher.locale;
    final next = selected.languageCode == 'hi';
    if (mounted && next != _deviceHindi) {
      setState(() => _deviceHindi = next);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _CopyLanguage(
    usesHindi: switch (widget.preference) {
      LocalePreference.en => false,
      LocalePreference.hi => true,
      LocalePreference.system => _deviceHindi,
    },
    deviceHindi: _deviceHindi,
    child: widget.child,
  );
}

class _CopyLanguage extends InheritedWidget {
  const _CopyLanguage({
    required this.usesHindi,
    required this.deviceHindi,
    required super.child,
  });

  final bool usesHindi;
  final bool deviceHindi;

  @override
  bool updateShouldNotify(_CopyLanguage oldWidget) =>
      oldWidget.usesHindi != usesHindi || oldWidget.deviceHindi != deviceHindi;
}
