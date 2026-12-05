import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/app_user.dart';
import '../core/auth/providers.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/pending_screen.dart';
import '../features/auth/splash_screen.dart';
import '../features/billing/presentation/bill_detail_screen.dart';
import '../features/billing/presentation/bill_editor_screen.dart';
import '../features/billing/presentation/billing_screen.dart';
import '../features/billing/presentation/billing_settings_screen.dart';
import '../features/dashboard/home_screen.dart';
import '../features/inventory/inventory_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/requests/requests_screen.dart';
import '../features/users/presentation/people_screen.dart';
import 'navigation.dart';
import 'responsive_shell.dart';

/// Pure redirect rule, kept separate so it can be unit tested.
String? redirectFor({
  required bool loading,
  required bool signedIn,
  required bool approved,
  required String location,
  required bool Function(String path) canOpen,
}) {
  if (loading) return location == '/splash' ? null : '/splash';
  if (!signedIn) return location == '/login' ? null : '/login';
  if (!approved) return location == '/pending' ? null : '/pending';
  if (location == '/login' ||
      location == '/pending' ||
      location == '/splash' ||
      location == '/') {
    return '/home';
  }
  if (!canOpen(location)) return '/home';
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final user = session.value;
      final role = user?.effectiveRole;
      return redirectFor(
        loading: session.isLoading && !session.hasValue,
        signedIn: user != null,
        approved: role?.isApproved ?? false,
        location: state.matchedLocation,
        canOpen: (path) {
          final dest = appDestinations.where(
            (d) => path == d.path || path.startsWith('${d.path}/'),
          );
          if (dest.isEmpty) return true;
          return dest.first.allowedFor(role ?? Role.pending);
        },
      );
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/home'),
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/pending', builder: (_, _) => const PendingScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            ResponsiveShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          GoRoute(
            path: '/inventory',
            builder: (_, _) => const InventoryScreen(),
          ),
          GoRoute(path: '/projects', builder: (_, _) => const ProjectsScreen()),
          GoRoute(path: '/requests', builder: (_, _) => const RequestsScreen()),
          GoRoute(
            path: '/billing',
            builder: (_, _) => const BillingScreen(),
            routes: [
              GoRoute(path: 'new', builder: (_, _) => const BillEditorScreen()),
              GoRoute(
                path: 'settings',
                builder: (_, _) => const BillingSettingsScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (_, state) =>
                    BillDetailScreen(billId: state.pathParameters['id']!),
                routes: [
                  GoRoute(
                    path: 'edit',
                    builder: (_, state) =>
                        BillEditorScreen(billId: state.pathParameters['id']),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(path: '/reports', builder: (_, _) => const ReportsScreen()),
          GoRoute(path: '/admin', builder: (_, _) => const PeopleScreen()),
        ],
      ),
    ],
  );
});
