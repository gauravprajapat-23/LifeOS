import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/security/life_os_crypto_channel.dart';
import '../bootstrap/database_provider.dart';
import '../bootstrap/security_provider.dart';
import '../bootstrap/preferences_provider.dart';
import '../setup/setup_screen.dart';
import '../../core/domain/repositories.dart';

/// Only verified-independent informational routes are exposed in P01.
/// Later personal-data routes must be added behind a tested session guard.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const LocalStorageScreen()),
      GoRoute(path: '/privacy', builder: (_, __) => const PrivacyScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const SetupScreen()),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SetupScreen(settings: true),
      ),
    ],
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('Page unavailable')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/'),
          child: const Text('Return to LifeOS'),
        ),
      ),
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

class LocalStorageScreen extends ConsumerWidget {
  const LocalStorageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(databaseProvider);
    final preferences = ref.watch(appPreferencesProvider).asData?.value;
    final setupDone = switch (preferences?.onboarding) {
      OnboardingState.completed || OnboardingState.skipped => true,
      _ => false,
    };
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
                  'Device setup',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                state.when(
                  loading: () => const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Checking local storage…'),
                    ],
                  ),
                  error: (_, __) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Local storage could not be opened.'),
                      const Text(
                        'Your existing data has not been intentionally reset. '
                        'Try opening it again; do not uninstall to recover data.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => ref.invalidate(databaseProvider),
                        child: const Text('Retry storage check'),
                      ),
                    ],
                  ),
                  data: (_) => const Text(
                    'Local database opened and checked. Private modules '
                    'remain disabled until their security checks are complete.',
                    key: Key('storage-ready'),
                  ),
                ),
                if (state.hasValue) ...[
                  const SizedBox(height: 16),
                  const _KeyStatus(),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.push(setupDone ? '/settings' : '/setup'),
                    child: Text(setupDone ? 'Settings' : 'Set up LifeOS'),
                  ),
                ],
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () => context.push('/privacy'),
                  child: const Text('Storage and privacy information'),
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
    return Text(
      state.when(
        loading: () => 'Checking private key state…',
        error: (_, __) => 'Private key state unavailable.',
        data: (value) => switch (value) {
          CryptoState.ready =>
            'Device key is accessible. Private features remain disabled.',
          CryptoState.uninitialized =>
            'Private key setup has not been performed.',
          CryptoState.unavailable =>
            'Private key state unavailable; no reset performed.',
        },
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Storage and privacy')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: const [
            Text('LifeOS is designed to keep core records on this device.'),
            SizedBox(height: 12),
            Text(
              'This foundation build does not collect personal records, '
              'require an account, advertise or sell subscriptions.',
            ),
            SizedBox(height: 12),
            Text(
              'Encrypted private storage and portable recovery require '
              'additional Android device verification before use.',
            ),
          ],
        ),
      ),
    );
  }
}
