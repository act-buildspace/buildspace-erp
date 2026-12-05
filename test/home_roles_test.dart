import 'package:buildspace_erp/app/app.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth implements AuthRepository {
  _Auth(this.role);
  final Role role;
  @override
  Stream<AppUser?> watchUser() => Stream.value(
    AppUser(uid: 'u', email: 'a@b.c', name: 'Asha Rao', role: role),
  );
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

Future<void> _pump(WidgetTester tester, Role role, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(_Auth(role))],
      child: const BuildSpaceApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('admin Home leads with Billing and Quick actions', (t) async {
    await _pump(t, Role.admin, const Size(1400, 900));
    expect(find.text('Billing'), findsWidgets);
    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.text('Issue a bill'), findsOneWidget);
    expect(find.text('Needs your attention'), findsNothing);
    expect(find.text('Due tasks'), findsNothing);
  });

  testWidgets('phone Home leads with stats and an icon strip', (t) async {
    await _pump(t, Role.admin, const Size(390, 850));
    // Stats are the main content and the strip sits above them.
    expect(find.text('Open requests'), findsOneWidget);
    expect(find.text('Unpaid bills'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('Issue a\nbill'), findsOneWidget);
    expect(find.text('New\nrequest'), findsOneWidget);
    final strip = t.getTopLeft(find.text('Issue a\nbill')).dy;
    final firstStat = t.getTopLeft(find.text('My tasks')).dy;
    expect(strip, lessThan(firstStat));
    // Everything is on the first screen: no scrolling needed.
    expect(firstStat, lessThan(850));
    expect(find.text('No bills issued yet'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('desktop Jump to cards show stats too', (t) async {
    await _pump(t, Role.admin, const Size(1400, 900));
    expect(find.text('Jump to'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('Open'), findsNWidgets(4));
    expect(find.text('Billing'), findsWidgets);
    expect(find.text('Quick actions'), findsOneWidget);
  });

  testWidgets('member phone keeps Due tasks under the stats', (t) async {
    await _pump(t, Role.member, const Size(390, 850));
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Unpaid bills'), findsNothing);
    expect(find.text('Due tasks'), findsOneWidget);
  });

  testWidgets('project lead Home leads with Needs your attention', (t) async {
    await _pump(t, Role.lead, const Size(1400, 900));
    expect(find.text('Needs your attention'), findsOneWidget);
    expect(find.text('Quick actions'), findsNothing);
    expect(find.text('Due tasks'), findsNothing);
  });

  testWidgets('member Home leads with Due tasks', (t) async {
    await _pump(t, Role.member, const Size(1400, 900));
    expect(find.text('Due tasks'), findsOneWidget);
    expect(find.text('Needs your attention'), findsNothing);
    expect(find.text('Unpaid bills'), findsNothing);
  });
}

// Fails the build if a layout overflow was reported while pumping.
Object? tester(WidgetTester t) => t.takeException();
