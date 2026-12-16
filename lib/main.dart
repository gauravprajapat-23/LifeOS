import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/lifeos_app.dart';
import 'app/bootstrap/error_policy.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureReleaseErrorPolicy();
  runApp(const ProviderScope(child: LifeOsApp()));
}
