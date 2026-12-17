import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/preferences_repository.dart';
import '../../core/domain/repositories.dart';
import 'database_provider.dart';

/// Publish validated preference access only after database opening succeeds.
final preferencesRepositoryProvider = FutureProvider<PreferencesRepository>((
  ref,
) async {
  final database = await ref.watch(databaseProvider.future);
  return DriftPreferencesRepository(database);
}, retry: (_, __) => null);

final appPreferencesProvider = StreamProvider<AppPreferences>((ref) async* {
  final repository = await ref.watch(preferencesRepositoryProvider.future);
  yield* repository.watch();
}, retry: (_, __) => null);
