import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/design/lifeos_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('compact large-text setup keeps form and all actions reachable', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 240));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2.5)),
          child: child!,
        ),
        home: LifeOsScreen(
          title: 'Setup',
          children: const [
            Text('First preference'),
            SizedBox(height: 180),
            Text('Last preference'),
          ],
          actionStatus: const LifeOsNotice(
            title: 'Could not save',
            message: 'Your selections are still here. Retry when ready.',
          ),
          actions: [
            OutlinedButton(
              onPressed: () => selected = 1,
              child: const Text('Previous'),
            ),
            TextButton(
              onPressed: () => selected = 2,
              child: const Text('Skip setup'),
            ),
            FilledButton(
              onPressed: () => selected = 3,
              child: const Text('Continue'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('First preference').hitTestable(), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
      isNull,
    );
    expect(find.byType(Scrollable), findsOneWidget);
    Future<void> reveal(Finder target) async {
      if (target.evaluate().isEmpty) {
        await tester.scrollUntilVisible(target, 100);
      }
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      expect(target.hitTestable(), findsOneWidget);
    }
    await reveal(find.text('Last preference'));
    await reveal(find.text('Could not save'));
    await reveal(find.widgetWithText(OutlinedButton, 'Previous'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Previous'));
    expect(selected, 1);
    await reveal(find.widgetWithText(TextButton, 'Skip setup'));
    await tester.tap(find.widgetWithText(TextButton, 'Skip setup'));
    expect(selected, 2);
    final next = find.widgetWithText(FilledButton, 'Continue');
    await reveal(next);
    await tester.tap(next);
    expect(selected, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('normal viewport retains sticky footer', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: LifeOsScreen(
          title: 'Settings',
          children: const [Text('Preferences')],
          actions: [FilledButton(onPressed: () {}, child: const Text('Save'))],
        ),
      ),
    );
    expect(find.text('Preferences').hitTestable(), findsOneWidget);
    expect(find.text('Save').hitTestable(), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).bottomNavigationBar,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });
}
