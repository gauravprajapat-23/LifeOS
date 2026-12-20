import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/repositories.dart';
import '../bootstrap/database_provider.dart';
import '../bootstrap/preferences_provider.dart';
import '../design/lifeos_screen.dart';
import '../design/lifeos_theme.dart';
import '../localization/lifeos_copy_scope.dart';

class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key, this.settings = false});

  final bool settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appPreferencesProvider);
    final hindi = LifeOsCopyScope.usesHindi(context);
    String copy(String en, String hi) => hindi ? hi : en;
    final recovery = state.when<Widget?>(
      skipLoadingOnRefresh: false,
      data: (_) => null,
      loading: () => LifeOsScreen(
        title: settings
            ? copy('Settings', 'सेटिंग्स')
            : copy('Set up LifeOS', 'LifeOS सेटअप करें'),
        children: [
          LifeOsNotice(
            title: copy('Loading preferences', 'प्राथमिकताएँ खुल रही हैं'),
            message: copy(
              'Opening local settings on this device.',
              'इस डिवाइस पर स्थानीय सेटिंग्स खोली जा रही हैं।',
            ),
            busy: true,
          ),
        ],
      ),
      error: (_, __) => LifeOsScreen(
        title: settings
            ? copy('Settings', 'सेटिंग्स')
            : copy('Set up LifeOS', 'LifeOS सेटअप करें'),
        children: [
          LifeOsNotice(
            title: copy('Settings unavailable', 'सेटिंग्स उपलब्ध नहीं हैं'),
            message: copy(
              'Your settings have not been reset.',
              'आपकी सेटिंग्स रीसेट नहीं की गई हैं।',
            ),
            action: OutlinedButton(
              onPressed: () {
                if (ref.read(databaseProvider).hasError) {
                  // The preferences provider depends on this open attempt.
                  // Reloading preferences alone would reuse the failed database.
                  ref.invalidate(databaseProvider);
                } else {
                  // Keep the open database when only the preferences read failed.
                  ref.invalidate(appPreferencesProvider);
                }
              },
              child: Text(copy('Retry', 'फिर कोशिश करें')),
            ),
          ),
        ],
      ),
    );
    // Keep the editor mounted while presenting recovery instead of its actions.
    final preferences = state.value;
    if (preferences == null) return recovery!;
    return _SetupForm(
      key: ValueKey(settings),
      initial: preferences,
      settings: settings,
      recovery: recovery,
    );
  }
}

class _SetupForm extends ConsumerStatefulWidget {
  const _SetupForm({
    super.key,
    required this.initial,
    required this.settings,
    this.recovery,
  });

  final AppPreferences initial;
  final bool settings;
  final Widget? recovery;

  @override
  ConsumerState<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState extends ConsumerState<_SetupForm> {
  ThemePreference? _themeEdit;
  LocalePreference? _localeEdit;
  final _moduleEdits = <PersonalModule, bool>{};

  ThemePreference get _theme => _themeEdit ?? widget.initial.theme;
  LocalePreference get _locale => _localeEdit ?? widget.initial.locale;
  bool _moduleEnabled(PersonalModule module) =>
      _moduleEdits[module] ?? widget.initial.modules[module] ?? false;
  late int _step = widget.initial.onboarding == OnboardingState.inProgress
      ? 1
      : 0;
  bool _busy = false;
  bool _failed = false;

  bool get _hindi => switch (_locale) {
    LocalePreference.en => false,
    LocalePreference.hi => true,
    LocalePreference.system => LifeOsCopyScope.deviceUsesHindi(context),
  };

  String _text(String english, String hindi) => _hindi ? hindi : english;

  bool get _canEdit {
    if (!mounted || _busy) return false;
    final state = ref.read(appPreferencesProvider);
    return !state.isLoading && state.asData != null;
  }

  Future<void> _save({
    OnboardingState? onboarding,
    required bool includeChoices,
    required VoidCallback afterSave,
  }) async {
    if (!_canEdit) return;
    setState(() {
      _failed = false;
      _busy = true;
    });
    try {
      final repository = await ref.read(preferencesRepositoryProvider.future);
      final current = await repository.read();
      // The landing screen may still show its previous watch snapshot.
      // A reopened wizard cannot change saved setup back to skipped.
      if (!widget.settings &&
          (current.onboarding == OnboardingState.completed ||
              current.onboarding == OnboardingState.skipped)) {
        if (mounted) context.go('/');
        return;
      }
      await repository.save(
        AppPreferences(
          theme: includeChoices ? _themeEdit ?? current.theme : current.theme,
          locale: includeChoices
              ? _localeEdit ?? current.locale
              : current.locale,
          modules: includeChoices
              ? {...current.modules, ..._moduleEdits}
              : current.modules,
          onboarding: onboarding ?? current.onboarding,
        ),
      );
      if (mounted) afterSave();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.recovery case final recovery?) {
      return PopScope(canPop: !_busy, child: recovery);
    }
    final preview = switch (_theme) {
      ThemePreference.light => LifeOsTheme.light,
      ThemePreference.dark => LifeOsTheme.dark,
      ThemePreference.amoled => LifeOsTheme.amoled,
      ThemePreference.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark
            ? LifeOsTheme.dark
            : LifeOsTheme.light,
    };
    final settings = widget.settings;
    final displayedStep = _step;
    // A second queued activation may arrive before Flutter paints the new
    // step. It must not be interpreted as that new step's action.
    bool isCurrentAction() => _canEdit && _step == displayedStep;
    return PopScope(
      canPop: !_busy,
      child: Theme(
        data: preview,
        child: LifeOsScreen(
          contentKey: settings ? null : ValueKey(displayedStep),
          title: settings
              ? _text('Settings', 'सेटिंग्स')
              : _text('Set up LifeOS', 'LifeOS सेटअप'),
          actions: [
            if (!settings && displayedStep > 0)
              OutlinedButton(
                onPressed: _busy
                    ? null
                    : () {
                        if (!isCurrentAction()) return;
                        setState(() => _step = displayedStep - 1);
                      },
                child: Text(_text('Previous', 'पिछला')),
              ),
            if (!settings)
              TextButton(
                onPressed: _busy
                    ? null
                    : () async {
                        if (!isCurrentAction()) return;
                        await _save(
                          onboarding: OnboardingState.skipped,
                          includeChoices: false,
                          afterSave: () => context.go('/'),
                        );
                      },
                child: Text(_text('Skip setup', 'सेटअप छोड़ें')),
              ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (!isCurrentAction()) return;
                      if (settings || displayedStep == 4) {
                        await _save(
                          onboarding: settings
                              ? null
                              : OnboardingState.completed,
                          includeChoices: true,
                          afterSave: () => context.go('/'),
                        );
                      } else if (displayedStep == 0) {
                        if (widget.initial.onboarding ==
                            OnboardingState.notStarted) {
                          await _save(
                            onboarding: OnboardingState.inProgress,
                            includeChoices: false,
                            afterSave: () => setState(() => _step = 1),
                          );
                        } else {
                          setState(() => _step = 1);
                        }
                      } else {
                        setState(() => _step = displayedStep + 1);
                      }
                    },
              child: Text(
                settings || displayedStep == 4
                    ? _text('Save', 'सहेजें')
                    : _text('Continue', 'आगे बढ़ें'),
              ),
            ),
          ],
          actionStatus: _busy
              ? LifeOsNotice(
                  title: _text('Saving', 'सहेज रहे हैं'),
                  message: _text(
                    'Writing local preferences.',
                    'स्थानीय प्राथमिकताएँ सहेजी जा रही हैं।',
                  ),
                  busy: true,
                )
              : _failed
              ? LifeOsNotice(
                  title: _text('Could not save', 'सहेजा नहीं जा सका'),
                  message: _text(
                    'Your selections are still here. Use the same action to retry.',
                    'आपके चयन यहीं हैं। दोबारा कोशिश के लिए वही बटन दबाएँ।',
                  ),
                )
              : null,
          children: [
            if (!settings)
              Text(_text('Step ${_step + 1} of 5', 'चरण ${_step + 1} / 5')),
            if (settings || _step == 0)
              LifeOsNotice(
                title: _text('A quieter way to plan', 'दिन की योजना, आसानी से'),
                message: _text(
                  'Choose how LifeOS looks and which modules you want. No account or internet is needed.',
                  'LifeOS का रूप और अपने मॉड्यूल चुनें। खाते या इंटरनेट की ज़रूरत नहीं है।',
                ),
              ),
            if (settings || _step == 1) ..._appearance(),
            if (settings || _step == 2) ..._moduleChoices(),
            if (settings || _step == 3) ..._privacy(),
            if (!settings && _step == 4)
              LifeOsNotice(
                title: _text('Save your setup', 'सेटअप सहेजें'),
                message: _text(
                  'These preferences are stored on this device. Personal records cannot be created yet.',
                  'ये प्राथमिकताएँ इस डिवाइस पर रहेंगी। निजी रिकॉर्ड अभी नहीं बनाए जा सकते।',
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _appearance() => [
    Semantics(
      header: true,
      child: Text(_text('Appearance and language', 'रूप और भाषा')),
    ),
    const SizedBox(height: 8),
    for (final option in ThemePreference.values)
      ListTile(
        title: Text(switch (option) {
          ThemePreference.system => _text(
            'System appearance',
            'डिवाइस जैसा रूप',
          ),
          ThemePreference.light => _text('Light', 'लाइट'),
          ThemePreference.dark => _text('Dark', 'डार्क'),
          ThemePreference.amoled => 'AMOLED',
        }),
        selected: _theme == option,
        trailing: _theme == option ? const Icon(Icons.check) : null,
        onTap: _busy
            ? null
            : () {
                if (_canEdit && option != _theme) {
                  setState(() => _themeEdit = option);
                }
              },
      ),
    for (final option in LocalePreference.values)
      ListTile(
        title: Text(switch (option) {
          LocalePreference.system => _text('System language', 'डिवाइस की भाषा'),
          LocalePreference.en => 'English',
          LocalePreference.hi => 'हिन्दी',
        }),
        selected: _locale == option,
        trailing: _locale == option ? const Icon(Icons.check) : null,
        onTap: _busy
            ? null
            : () {
                if (_canEdit && option != _locale) {
                  setState(() => _localeEdit = option);
                }
              },
      ),
  ];

  List<Widget> _moduleChoices() => [
    LifeOsNotice(
      title: _text('Module preferences', 'मॉड्यूल की प्राथमिकताएँ'),
      message: _text(
        'Choose what you want to use when it is available. These switches do not unlock modules in this build.',
        'उन मॉड्यूल को चुनें जिन्हें आप उपलब्ध होने पर इस्तेमाल करना चाहते हैं। ये स्विच इस बिल्ड में मॉड्यूल नहीं खोलते।',
      ),
    ),
    for (final module in PersonalModule.values)
      SwitchListTile(
        title: Text(switch (module) {
          PersonalModule.planner => _text('Planner', 'प्लानर'),
          PersonalModule.habits => _text('Habits', 'आदतें'),
          PersonalModule.diary => _text('Diary', 'डायरी'),
          PersonalModule.mood => _text('Mood', 'मूड'),
          PersonalModule.finance => _text('Finance', 'खर्च और पैसे'),
          PersonalModule.goals => _text('Goals', 'लक्ष्य'),
          PersonalModule.events => _text('Important dates', 'ज़रूरी तारीखें'),
          PersonalModule.vault => _text('Document vault', 'दस्तावेज़'),
          PersonalModule.water => _text('Water', 'पानी'),
          PersonalModule.sleep => _text('Sleep', 'नींद'),
          PersonalModule.lifeScore => _text('Life score', 'लाइफ़ स्कोर'),
          PersonalModule.insights => _text('Insights', 'जानकारी'),
          PersonalModule.recap => _text('Recap', 'सारांश'),
        }),
        value: _moduleEnabled(module),
        onChanged: _busy
            ? null
            : (enabled) {
                if (_canEdit) setState(() => _moduleEdits[module] = enabled);
              },
      ),
  ];

  List<Widget> _privacy() => [
    LifeOsNotice(
      title: _text('Local storage and privacy', 'स्थानीय स्टोरेज और निजता'),
      message: _text(
        'Setup stays on this device. Losing or resetting the device can remove local data. A portable backup is not available yet.',
        'सेटअप इसी डिवाइस पर रहता है। डिवाइस खोने या रीसेट करने पर डेटा मिट सकता है। पोर्टेबल बैकअप अभी उपलब्ध नहीं है।',
      ),
    ),
    LifeOsNotice(
      title: _text('Permissions are optional', 'अनुमतियाँ वैकल्पिक हैं'),
      message: _text(
        'Setup does not request permissions. If reminders become available, you can choose whether to allow notifications.',
        'सेटअप कोई अनुमति नहीं माँगता। रिमाइंडर उपलब्ध होने पर नोटिफ़िकेशन की अनुमति देना आपकी पसंद होगी।',
      ),
    ),
  ];
}
