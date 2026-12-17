import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/security/life_os_crypto_channel.dart';
import 'database_provider.dart';

final recordCryptoProvider = Provider<RecordCrypto>(
  (ref) => const LifeOsCryptoChannel(),
);

/// Inspection only. A missing or corrupted key is never silently replaced.
/// Fresh-store initialization requires a separate verified workflow.
final cryptoStateProvider = FutureProvider<CryptoState>((ref) async {
  final crypto = ref.watch(recordCryptoProvider);
  await ref.watch(databaseProvider.future);
  return crypto.inspectState();
}, retry: (_, __) => null);
