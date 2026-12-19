import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/domain/repositories.dart';
import '../design/lifeos_screen.dart';
import '../localization/lifeos_copy_scope.dart';

/// The public Home never opens private records or treats a preference as access.
class LifeOsHomeScreen extends StatelessWidget {
  const LifeOsHomeScreen({super.key, required this.preferences});

  final AppPreferences preferences;

  @override
  Widget build(BuildContext context) {
    final hindi = LifeOsCopyScope.usesHindi(context);
    String copy(String en, String hi) => hindi ? hi : en;
    final count = preferences.modules.values.where((value) => value).length;
    final theme = Theme.of(context);

    return LifeOsScreen(
      title: 'LifeOS',
      actions: [
        FilledButton.icon(
          onPressed: () => context.push('/settings'),
          icon: const Icon(Icons.settings_outlined),
          label: Text(copy('Settings', 'सेटिंग्स')),
        ),
      ],
      children: [
        Semantics(
          header: true,
          child: Text(
            copy('Home', 'होम'),
            key: const Key('lifeos-home'),
            style: theme.textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          copy(
            'Your preferences stay on this device.',
            'आपकी प्राथमिकताएँ इसी डिवाइस पर रहती हैं।',
          ),
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: 16),
        LifeOsNotice(
          title: copy('Module preferences', 'मॉड्यूल की प्राथमिकताएँ'),
          message: count == 0
              ? copy(
                  'No modules selected yet. You can choose them in Settings.',
                  'अभी कोई मॉड्यूल नहीं चुना गया है। आप सेटिंग्स में चुन सकते हैं।',
                )
              : copy(
                  '$count selected in Settings.',
                  'सेटिंग्स में $count चुने गए हैं।',
                ),
        ),
        const SizedBox(height: 8),
        Text(
          copy(
            'Personal modules are not available in this build. Selecting one saves a preference; it does not turn the module on.',
            'इस बिल्ड में निजी मॉड्यूल उपलब्ध नहीं हैं। किसी मॉड्यूल को चुनने से सिर्फ प्राथमिकता सहेजी जाती है।',
          ),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => context.push('/device-storage'),
          icon: const Icon(Icons.storage_outlined),
          label: Text(copy('Device storage', 'डिवाइस स्टोरेज')),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.push('/privacy'),
          icon: const Icon(Icons.shield_outlined),
          label: Text(
            copy(
              'Storage and privacy information',
              'स्टोरेज और निजता की जानकारी',
            ),
          ),
        ),
      ],
    );
  }
}
