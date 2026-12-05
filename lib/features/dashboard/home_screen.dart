import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/brand_colors.dart';
import '../../core/auth/app_user.dart';
import '../../core/auth/providers.dart';
import '../../shared/widgets/page_scaffold.dart';
import '../notifications/presentation/notifications_panel.dart';
import '../users/application/users_providers.dart';
import 'home_panels.dart';
import 'home_stats.dart';

/// Role-aware home.
///
/// Phone: the stat cards lead, and the quick actions are an icon strip above
/// them, so nothing needs scrolling to reach.
/// Desktop: role panels first (admin: billing and quick actions; lead: what
/// needs attention; member: due tasks), then the stat cards under "Jump to".
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(sessionProvider).value;
    final role = ref.watch(roleProvider);
    final first = (user?.name ?? '').split(' ').first;
    final accent = theme.brightness == Brightness.dark
        ? BrandColors.amber
        : BrandColors.amberText;
    final phone = MediaQuery.sizeOf(context).width < 600;
    final stats = ref.watch(homeStatsProvider);
    final waiting = role.isAdmin
        ? (ref.watch(peopleViewProvider).value?.waiting.length ?? 0)
        : 0;

    final shown = [
      HomeStat.tasks,
      HomeStat.requests,
      HomeStat.lowStock,
      if (role.canManageProjects) HomeStat.unpaidBills,
    ];

    final cards = LayoutBuilder(
      builder: (context, c) {
        final columns = phone ? 2 : (c.maxWidth >= 720 ? shown.length : 2);
        final gap = phone ? 12.0 : 12.0;
        final w = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in shown)
              SizedBox(
                width: w,
                child: StatCard(stat: s, value: stats[s], compact: phone),
              ),
          ],
        );
      },
    );

    return PageScaffold(
      title: first.isEmpty ? 'Hello' : 'Hello, $first',
      subtitle: 'Signed in as ${role.label}',
      children: phone
          ? [
              QuickActionStrip(actions: _quickActions(role, waiting)),
              const SizedBox(height: 16),
              cards,
              ..._attentionPanel(role),
            ]
          : [
              if (waiting > 0) ...[
                Card(
                  child: ListTile(
                    leading: Icon(
                      Icons.person_add_alt_1_outlined,
                      color: accent,
                    ),
                    title: Text(
                      waiting == 1
                          ? '1 person is waiting for approval'
                          : '$waiting people are waiting for approval',
                    ),
                    trailing: FilledButton(
                      onPressed: () => showNotifications(context),
                      child: const Text('Review'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              ..._lead(role, waiting),
              const SizedBox(height: 28),
              Text('Jump to', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              cards,
            ],
    );
  }

  /// Icon strip on a phone. Same jobs as the desktop quick actions.
  List<QuickAction> _quickActions(Role role, int waiting) => switch (role) {
    Role.admin => [
      const QuickAction(
        'Issue a bill',
        Icons.receipt_long_outlined,
        '/billing',
      ),
      const QuickAction('Add component', Icons.add_box_outlined, '/inventory'),
      const QuickAction(
        'New request',
        Icons.shopping_cart_outlined,
        '/requests',
      ),
      QuickAction(
        'People',
        Icons.admin_panel_settings_outlined,
        '/admin',
        badge: waiting,
      ),
    ],
    Role.lead => const [
      QuickAction('New request', Icons.shopping_cart_outlined, '/requests'),
      QuickAction('Projects', Icons.view_kanban_outlined, '/projects'),
      QuickAction('Inventory', Icons.inventory_2_outlined, '/inventory'),
      QuickAction('Draft a bill', Icons.receipt_long_outlined, '/billing'),
    ],
    _ => const [
      QuickAction('New request', Icons.shopping_cart_outlined, '/requests'),
      QuickAction('My tasks', Icons.task_alt, '/projects'),
      QuickAction('Inventory', Icons.inventory_2_outlined, '/inventory'),
    ],
  };

  /// Below the stats on a phone: leads and members keep their main panel.
  List<Widget> _attentionPanel(Role role) => switch (role) {
    Role.lead || Role.member => [const SizedBox(height: 16), ..._lead(role, 0)],
    _ => const [],
  };

  /// The panels each role sees first on desktop.
  List<Widget> _lead(Role role, int waiting) {
    switch (role) {
      case Role.admin:
        const billing = HomePanel(
          title: 'Billing',
          actionLabel: 'Open billing',
          actionPath: '/billing',
          child: PanelEmpty(
            icon: Icons.receipt_long_outlined,
            message: 'No bills issued yet',
            hint: 'Unpaid bills and the amount outstanding appear here.',
          ),
        );
        final actions = QuickActionsPanel(
          actions: [
            const QuickAction(
              'Issue a bill',
              Icons.receipt_long_outlined,
              '/billing',
            ),
            const QuickAction(
              'Add a component',
              Icons.add_box_outlined,
              '/inventory',
            ),
            const QuickAction(
              'New request',
              Icons.shopping_cart_outlined,
              '/requests',
            ),
            QuickAction(
              'People and access',
              Icons.admin_panel_settings_outlined,
              '/admin',
              badge: waiting,
            ),
          ],
        );
        return [_TwoUp(primary: billing, secondary: actions)];
      case Role.lead:
        return const [
          HomePanel(
            title: 'Needs your attention',
            actionLabel: 'Open requests',
            actionPath: '/requests',
            child: PanelEmpty(
              icon: Icons.check_circle_outline,
              message: 'Nothing is waiting for you',
              hint: 'Requests to approve and handovers due appear here.',
            ),
          ),
        ];
      case Role.member:
        return const [
          HomePanel(
            title: 'Due tasks',
            actionLabel: 'Open projects',
            actionPath: '/projects',
            child: PanelEmpty(
              icon: Icons.task_alt,
              message: 'No tasks due',
              hint: 'Cards assigned to you, soonest first, appear here.',
            ),
          ),
        ];
      case Role.pending:
        return const [];
    }
  }
}

/// Primary panel beside a narrower one on wide windows; stacked when narrow.
class _TwoUp extends StatelessWidget {
  const _TwoUp({required this.primary, required this.secondary});
  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < 760) {
        return Column(
          children: [primary, const SizedBox(height: 16), secondary],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: primary),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: secondary),
        ],
      );
    },
  );
}
