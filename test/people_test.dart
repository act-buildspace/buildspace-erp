import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/features/users/application/people.dart';
import 'package:buildspace_erp/features/users/application/users_providers.dart';
import 'package:buildspace_erp/features/users/domain/user_directory.dart';
import 'package:buildspace_erp/features/users/presentation/people_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

AppUser _u(String uid, String name, Role role, {bool active = true}) => AppUser(
  uid: uid,
  email: '$uid@x.in',
  name: name,
  role: role,
  active: active,
);

class _FakeDirectory implements UserDirectory {
  _FakeDirectory(this.users, {this.fail = false});
  final List<AppUser> users;
  final bool fail;
  final calls = <(String, Role, bool)>[];

  @override
  Stream<List<AppUser>> watchAll() => Stream.value(users);

  @override
  Future<void> setAccess(
    String uid, {
    required Role role,
    required bool active,
  }) async {
    if (fail) {
      throw const UserDirectoryFailure('Only an admin can change access.');
    }
    calls.add((uid, role, active));
  }
}

void main() {
  group('PeopleView', () {
    test('splits waiting from others and sorts by name', () {
      final view = PeopleView.from([
        _u('1', 'Zed', Role.member),
        _u('2', 'asha', Role.pending),
        _u('3', 'Bo', Role.pending),
        _u('4', 'Old', Role.pending, active: false),
      ]);
      expect(view.waiting.map((u) => u.name), ['asha', 'Bo']);
      expect(view.others.map((u) => u.name), ['Old', 'Zed']);
      expect(view.total, 4);
    });
  });

  group('AccessActions', () {
    test('approve sets role and active', () async {
      final dir = _FakeDirectory([]);
      final r = await AccessActions(
        dir,
      ).approve(_u('2', 'Asha', Role.pending), Role.lead);
      expect(r.ok, isTrue);
      expect(dir.calls.single, ('2', Role.lead, true));
    });

    test('decline deactivates as pending', () async {
      final dir = _FakeDirectory([]);
      await AccessActions(dir).decline(_u('2', 'Asha', Role.pending));
      expect(dir.calls.single, ('2', Role.pending, false));
    });

    test('reactivating a never-approved person makes them a member', () async {
      final dir = _FakeDirectory([]);
      await AccessActions(
        dir,
      ).reactivate(_u('2', 'Asha', Role.pending, active: false));
      expect(dir.calls.single, ('2', Role.member, true));
    });

    test('failure becomes a message, not a throw', () async {
      final r = await AccessActions(
        _FakeDirectory([], fail: true),
      ).deactivate(_u('2', 'Asha', Role.member));
      expect(r.ok, isFalse);
      expect(r.message, contains('admin'));
    });
  });

  testWidgets('People screen approves a waiting person', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = _FakeDirectory([
      _u('2', 'Asha Rao', Role.pending),
      _u('3', 'Ravi K', Role.member),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [userDirectoryProvider.overrideWithValue(dir)],
        child: const MaterialApp(home: Scaffold(body: PeopleScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asha Rao'), findsOneWidget);
    expect(find.text('Ravi K'), findsOneWidget);
    await tester.tap(find.text('Approve as member'));
    await tester.pumpAndSettle();
    // Nothing changes until the second step is confirmed.
    expect(dir.calls, isEmpty);
    expect(find.text('Approve Asha Rao as member?'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Approve as member'),
      ),
    );
    await tester.pumpAndSettle();
    expect(dir.calls.single, ('2', Role.member, true));
    expect(find.text('Asha Rao approved as member'), findsOneWidget);
  });

  testWidgets('cancelling the confirmation changes nothing', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dir = _FakeDirectory([_u('2', 'Asha Rao', Role.pending)]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [userDirectoryProvider.overrideWithValue(dir)],
        child: const MaterialApp(home: Scaffold(body: PeopleScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.text('Decline Asha Rao?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(dir.calls, isEmpty);
  });
}
