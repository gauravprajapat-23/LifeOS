import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';

/// The composition root owns a single database for this provider container.
/// Closing during startup or retry must not leave another connection alive.
final databaseProvider = FutureProvider<LifeOsDatabase>((ref) async {
  LifeOsDatabase? database;
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
    final current = database;
    database = null;
    if (current != null) {
      unawaited(current.close().catchError((Object _) {}));
    }
  });

  try {
    final opened = await LifeOsDatabase.open();
    if (disposed) {
      await opened.close();
      throw StateError('database_provider_disposed');
    }
    database = opened;
    await opened.ready();
    if (disposed) {
      throw StateError('database_provider_disposed');
    }
    return opened;
  } catch (_) {
    final current = database;
    database = null;
    if (current != null) {
      await current.close();
    }
    rethrow;
  }
}, retry: (_, __) => null);
