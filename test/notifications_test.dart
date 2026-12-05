import 'package:buildspace_erp/app/app.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/providers.dart';
import 'package:buildspace_erp/features/notifications/application/notifications_providers.dart';
import 'package:buildspace_erp/features/notifications/presentation/notification_bell.dart';
import 'package:buildspace_erp/features/users/application/users_providers.dart';
import 'package:buildspace_erp/features/users/domain/user_directory.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth implements AuthRepository {
  _Auth(this.role);
  final Role role;
  @override
  Stream<AppUser?> watchUser() => Stream.value(
    AppUser(uid: 'me', email: 'me@x.in', name: 'Admin One', role: role),
  );
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

class _Directory implements UserDirectory {
  final calls = <(String, Role, bool)>[];
  @override
  Stream<List<AppUser>> watchAll() => Stream.value(const [
    AppUser(
      uid: 'p1',
      email: 'asha@x.in',
      name: 'Asha Rao',
      role: Role.pending,
    ),
  ]);
  @override
  Future<void> setAccess(
    String uid, {
    required Role role,
    required bool active,
  }) async => calls.add((uid, role, active));
}

Future<_Directory> _pump(WidgetTester tester, Role role, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final dir = _Directory();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(_Auth(role)),
        userDirectoryProvider.overrideWithValue(dir),
      ],
      child: const BuildSpaceApp(),
    ),
  );
  await tester.pumpAndSettle();
  return dir;
}

void main() {
  testWidgets('admin sees a waiting sign-in on the bell', (tester) async {
    await _pump(tester, Role.admin, const Size(1400, 900));
    expect(find.byType(NotificationBell), findsOneWidget);
    expect(find.byTooltip('Notifications, 1 needs you'), findsOneWidget);
  });

  testWidgets('admin approves from the notification', (tester) async {
    final dir = await _pump(tester, Role.admin, const Size(1400, 900));
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    expect(find.text('Asha Rao asked to join'), findsOneWidget);
    await tester.tap(find.text('As project lead'));
    await tester.pumpAndSettle();
    expect(dir.calls, isEmpty, reason: 'needs the second step');
    expect(find.text('Approve Asha Rao as project lead?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Approve as project lead'),
      ),
    );
    await tester.pumpAndSettle();
    expect(dir.calls.single, ('p1', Role.lead, true));
    expect(find.textContaining('approved as project lead'), findsOneWidget);
  });

  testWidgets('admin declines from the notification', (tester) async {
    final dir = await _pump(tester, Role.admin, const Size(1400, 900));
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(dir.calls, isEmpty);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Decline Asha'),
      ),
    );
    await tester.pumpAndSettle();
    expect(dir.calls.single, ('p1', Role.pending, false));
  });

  testWidgets('cancelling leaves the notification untouched', (tester) async {
    final dir = await _pump(tester, Role.admin, const Size(1400, 900));
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve as member'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(dir.calls, isEmpty);
    expect(find.text('Asha Rao asked to join'), findsOneWidget);
  });

  testWidgets('phone opens notifications as a sheet', (tester) async {
    await _pump(tester, Role.admin, const Size(390, 850));
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    expect(find.text('Approve as member'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('members have none and see the all-caught-up note', (
    tester,
  ) async {
    await _pump(tester, Role.member, const Size(1400, 900));
    expect(find.byTooltip('Notifications'), findsOneWidget);
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
    expect(find.text('You are all caught up'), findsOneWidget);
  });

  test('sources are empty for non-admins', () {
    final c = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(_Auth(Role.lead)),
        userDirectoryProvider.overrideWithValue(_Directory()),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(notificationsProvider), isEmpty);
  });
}
