import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/security/life_os_crypto_channel.dart';
import '../bootstrap/database_provider.dart';
import '../bootstrap/security_provider.dart';
import '../bootstrap/preferences_provider.dart';
import '../design/lifeos_screen.dart';
import '../home/lifeos_home_screen.dart';
import '../setup/setup_screen.dart';
import '../localization/lifeos_copy_scope.dart';
import '../../core/domain/repositories.dart';

String _copy(BuildContext context, String en, String hi) =>
    LifeOsCopyScope.usesHindi(context) ? hi : en;

/// Only verified-independent informational routes are exposed in P01.
/// Later personal-data routes must be added behind a tested session guard.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const _LandingScreen()),
      GoRoute(
        path: '/device-storage',
        builder: (_, __) => const LocalStorageScreen(),
      ),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const SetupScreen()),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SetupScreen(settings: true),
      ),
    ],
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(
        title: Text(_copy(context, 'Page unavailable', 'पेज उपलब्ध नहीं है')),
      ),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/'),
          child: Text(_copy(context, 'Return to LifeOS', 'LifeOS पर लौटें')),
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

class _LandingScreen extends ConsumerWidget {
  const _LandingScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storage = ref.watch(databaseProvider);
    if (storage.asData == null) return const LocalStorageScreen();
    final preferences = ref.watch(appPreferencesProvider);
    return preferences.when(
      skipLoadingOnRefresh: false,
      data: (value) => switch (value.onboarding) {
        OnboardingState.completed ||
        OnboardingState.skipped => LifeOsHomeScreen(preferences: value),
        _ => const LocalStorageScreen(showSetupAction: true),
      },
      loading: () => LifeOsScreen(
        title: 'LifeOS',
        children: [
          LifeOsNotice(
            title: _copy(context, 'Opening LifeOS…', 'LifeOS खुल रहा है…'),
            message: _copy(
              context,
              'Reading saved preferences.',
              'सहेजी गई प्राथमिकताएँ पढ़ी जा रही हैं।',
            ),
            busy: true,
          ),
        ],
      ),
      error: (_, __) => LifeOsScreen(
        title: 'LifeOS',
        children: [
          LifeOsNotice(
            title: _copy(
              context,
              'Preferences unavailable',
              'प्राथमिकताएँ उपलब्ध नहीं हैं',
            ),
            message: _copy(
              context,
              'Your settings have not been reset.',
              'आपकी सेटिंग्स रीसेट नहीं की गई हैं।',
            ),
            action: OutlinedButton(
              onPressed: () => ref.invalidate(appPreferencesProvider),
              child: Text(
                _copy(context, 'Retry preferences', 'फिर कोशिश करें'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LocalStorageScreen extends ConsumerWidget {
  const LocalStorageScreen({super.key, this.showSetupAction = false});

  final bool showSetupAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(databaseProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('LifeOS')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                Text(
                  _copy(context, 'Device setup', 'डिवाइस सेटअप'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                state.when(
                  skipLoadingOnRefresh: false,
                  loading: () => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LinearProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        _copy(
                          context,
                          'Checking local storage…',
                          'स्थानीय स्टोरेज की जाँच हो रही है…',
                        ),
                      ),
                    ],
                  ),
                  error: (_, __) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _copy(
                          context,
                          'Local storage could not be opened.',
                          'स्थानीय स्टोरेज नहीं खुल सका।',
                        ),
                      ),
                      Text(
                        _copy(
                          context,
                          'Your existing data has not been intentionally reset. '
                              'Try opening it again; do not uninstall to recover data.',
                          'आपके मौजूदा डेटा को जानबूझकर रीसेट नहीं किया गया है। फिर से खोलने की कोशिश करें; डेटा वापस पाने के लिए ऐप अनइंस्टॉल न करें।',
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          if (!ref.read(databaseProvider).isLoading) {
                            ref.invalidate(databaseProvider);
                          }
                        },
                        child: Text(
                          _copy(
                            context,
                            'Retry storage check',
                            'स्टोरेज की जाँच फिर करें',
                          ),
                        ),
                      ),
                    ],
                  ),
                  data: (_) => Text(
                    _copy(
                      context,
                      'Local database opened and checked. Private modules '
                          'remain disabled until their security checks are complete.',
                      'स्थानीय डेटाबेस खोलकर जाँच लिया गया है। सुरक्षा जाँच पूरी होने तक निजी मॉड्यूल बंद रहेंगे।',
                    ),
                    key: const Key('storage-ready'),
                  ),
                ),
                if (!state.isLoading && state.asData != null) ...[
                  const SizedBox(height: 16),
                  const _KeyStatus(),
                  if (showSetupAction) ...[
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.push('/setup'),
                      child: Text(
                        _copy(context, 'Set up LifeOS', 'LifeOS सेटअप करें'),
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () => context.push('/privacy'),
                  child: Text(
                    _copy(
                      context,
                      'Storage and privacy information',
                      'स्टोरेज और निजता की जानकारी',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KeyStatus extends ConsumerWidget {
  const _KeyStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cryptoStateProvider);
    Widget unavailable(String message) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => ref.invalidate(cryptoStateProvider),
          child: Text(
            _copy(
              context,
              'Retry key status',
              'निजी कुंजी की स्थिति फिर जाँचें',
            ),
          ),
        ),
      ],
    );
    return state.when(
      skipLoadingOnRefresh: false,
      loading: () => Text(
        _copy(
          context,
          'Checking private key state…',
          'निजी कुंजी की स्थिति जाँची जा रही है…',
        ),
      ),
      error: (_, __) => unavailable(
        _copy(
          context,
          'Private key state unavailable.',
          'निजी कुंजी की स्थिति उपलब्ध नहीं है।',
        ),
      ),
      data: (value) => switch (value) {
        CryptoState.ready => Text(
          _copy(
            context,
            'Device key is accessible. Private features remain disabled.',
            'डिवाइस की कुंजी उपलब्ध है। निजी सुविधाएँ अभी बंद हैं।',
          ),
        ),
        CryptoState.uninitialized => Text(
          _copy(
            context,
            'Private key setup has not been performed.',
            'निजी कुंजी का सेटअप अभी नहीं हुआ है।',
          ),
        ),
        CryptoState.unavailable => unavailable(
          _copy(
            context,
            'Private key state unavailable; no reset performed.',
            'निजी कुंजी की स्थिति उपलब्ध नहीं है; कोई रीसेट नहीं किया गया।',
          ),
        ),
      },
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_copy(context, 'Storage and privacy', 'स्टोरेज और निजता')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              _copy(
                context,
                'LifeOS is designed to keep core records on this device.',
                'LifeOS मुख्य रिकॉर्ड इसी डिवाइस पर रखने के लिए बनाया गया है।',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _copy(
                context,
                'This foundation build does not collect personal records, '
                    'require an account, advertise or sell subscriptions.',
                'यह बुनियादी संस्करण निजी रिकॉर्ड इकट्ठा नहीं करता, खाते की ज़रूरत नहीं है, विज्ञापन नहीं दिखाता और सब्सक्रिप्शन नहीं बेचता।',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _copy(
                context,
                'Encrypted private storage and portable recovery require '
                    'additional Android device verification before use.',
                'एन्क्रिप्टेड निजी स्टोरेज और डेटा की पोर्टेबल रिकवरी इस्तेमाल करने से पहले Android डिवाइस पर अतिरिक्त जाँच ज़रूरी है।',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
