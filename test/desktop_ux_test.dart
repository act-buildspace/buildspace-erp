import 'package:buildspace_erp/app/app.dart';
import 'package:buildspace_erp/app/theme/theme_mode_controller.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth implements AuthRepository {
  @override
  Stream<AppUser?> watchUser() => Stream.value(
    const AppUser(uid: 'u', email: 'a@b.c', name: 'Asha Rao', role: Role.admin),
  );
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

Future<ProviderContainer> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [authRepositoryProvider.overrideWithValue(_Auth())],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const BuildSpaceApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  test('text boost grows with the window', () {
    expect(desktopTextBoost(1280), 1.0);
    expect(desktopTextBoost(1800), 1.15);
    expect(desktopTextBoost(2576), 1.3);
  });

  testWidgets('Alt+2 jumps to the second page', (tester) async {
    await _pump(tester);
    expect(find.text('Hello, Asha'), findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
    await tester.pumpAndSettle();
    expect(find.text('Coming in Phase 1'), findsOneWidget);
  });

  testWidgets('Ctrl+K opens the palette and Enter opens a page', (
    tester,
  ) async {
    await _pump(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(find.text('Go to a page'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'bill');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Coming in Phase 4'), findsOneWidget);
  });

  testWidgets('theme defaults to light and cycles', (tester) async {
    final c = await _pump(tester);
    expect(c.read(themeModeProvider), ThemeMode.light);
    c.read(themeModeProvider.notifier).cycle();
    await tester.pumpAndSettle();
    expect(c.read(themeModeProvider), ThemeMode.dark);
    c.read(themeModeProvider.notifier).cycle();
    expect(c.read(themeModeProvider), ThemeMode.system);
  });
}
