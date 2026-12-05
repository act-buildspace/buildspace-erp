import 'package:buildspace_erp/app/app.dart';
import 'package:buildspace_erp/app/navigation.dart';
import 'package:buildspace_erp/app/router.dart';
import 'package:buildspace_erp/app/shell_sidebar.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.user);
  final AppUser? user;

  @override
  Stream<AppUser?> watchUser() => Stream.value(user);
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

AppUser _user(Role role, {bool active = true}) => AppUser(
  uid: 'u1',
  email: 'a@b.c',
  name: 'Asha Rao',
  role: role,
  active: active,
);

Future<void> _pump(WidgetTester tester, AppUser? user, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authRepositoryProvider.overrideWithValue(_FakeAuth(user))],
      child: const BuildSpaceApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Role', () {
    test('parses unknown values as pending', () {
      expect(Role.parse('admin'), Role.admin);
      expect(Role.parse('lead'), Role.lead);
      expect(Role.parse('nonsense'), Role.pending);
      expect(Role.parse(null), Role.pending);
    });

    test('deactivated user is treated as pending', () {
      expect(_user(Role.admin, active: false).effectiveRole, Role.pending);
    });

    test('destinations follow role', () {
      List<String> paths(Role r) =>
          destinationsFor(r).map((d) => d.path).toList();
      expect(paths(Role.pending), isEmpty);
      expect(paths(Role.member), isNot(contains('/billing')));
      expect(paths(Role.member), isNot(contains('/admin')));
      expect(paths(Role.lead), contains('/billing'));
      expect(paths(Role.lead), isNot(contains('/admin')));
      expect(paths(Role.admin), containsAll(['/billing', '/admin']));
    });
  });

  group('redirectFor', () {
    String? r(
      String loc, {
      bool loading = false,
      bool signedIn = true,
      bool approved = true,
      bool canOpen = true,
    }) => redirectFor(
      loading: loading,
      signedIn: signedIn,
      approved: approved,
      location: loc,
      canOpen: (_) => canOpen,
    );

    test(
      'loading shows the splash, never login',
      () => expect(r('/login', loading: true), '/splash'),
    );
    test(
      'stays on splash while loading',
      () => expect(r('/splash', loading: true), isNull),
    );
    test(
      'splash leaves for home once signed in',
      () => expect(r('/splash'), '/home'),
    );
    test(
      'splash leaves for login once known signed out',
      () => expect(r('/splash', signedIn: false), '/login'),
    );
    test(
      'signed out goes to login',
      () => expect(r('/home', signedIn: false), '/login'),
    );
    test(
      'signed out stays on login',
      () => expect(r('/login', signedIn: false), isNull),
    );
    test(
      'unapproved goes to pending',
      () => expect(r('/home', approved: false), '/pending'),
    );
    test('approved leaves login', () => expect(r('/login'), '/home'));
    test(
      'blocked route returns home',
      () => expect(r('/admin', canOpen: false), '/home'),
    );
  });

  group('App', () {
    testWidgets('signed out shows login with setup notice', (tester) async {
      await _pump(tester, null, const Size(900, 900));
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.textContaining('Setup needed'), findsOneWidget);
    });

    testWidgets('pending user sees only the waiting screen', (tester) async {
      await _pump(tester, _user(Role.pending), const Size(900, 900));
      expect(find.text('Waiting for approval'), findsOneWidget);
      expect(find.text('Inventory'), findsNothing);
    });

    testWidgets('admin on desktop gets sidebar with Admin', (tester) async {
      await _pump(tester, _user(Role.admin), const Size(1280, 800));
      expect(
        find.descendant(
          of: find.byType(AppSidebar),
          matching: find.byIcon(Icons.admin_panel_settings_outlined),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AppSidebar),
          matching: find.text('Billing'),
        ),
        findsOneWidget,
      );
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('member on tablet gets rail without Billing', (tester) async {
      await _pump(tester, _user(Role.member), const Size(800, 900));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Billing'), findsNothing);
      expect(find.text('Admin'), findsNothing);
    });

    testWidgets('admin on phone gets bottom bar with More', (tester) async {
      await _pump(tester, _user(Role.admin), const Size(390, 800));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('More'), findsOneWidget);
    });
  });
}
