import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/app_user.dart';
import '../core/auth/providers.dart';
import '../shared/widgets/brand_logo.dart';
import '../features/notifications/presentation/notification_bell.dart';
import 'command_palette.dart';
import 'navigation.dart';
import 'shell_phone.dart';
import 'shell_sidebar.dart';
import 'theme/brand_colors.dart';

/// Phone: bottom bar. Tablet: rail. Desktop: sidebar.
class Breakpoints {
  const Breakpoints._();
  static const tablet = 600.0;
  static const desktop = 1024.0;
}

class ResponsiveShell extends ConsumerWidget {
  const ResponsiveShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider).value;
    final role = user?.effectiveRole ?? Role.pending;
    final items = destinationsFor(role);
    var index = items.indexWhere(
      (d) => location == d.path || location.startsWith('${d.path}/'),
    );
    if (index < 0) index = 0;

    void go(int i) => context.go(items[i].path);

    final shortcuts = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
          showCommandPalette(context, items),
      for (var i = 0; i < items.length && i < 9; i++)
        SingleActivator(_digits[i], alt: true): () => go(i),
    };

    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        autofocus: true,
        child: _layout(context, items, index, user),
      ),
    );
  }

  static final _digits = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
    LogicalKeyboardKey.digit7,
    LogicalKeyboardKey.digit8,
    LogicalKeyboardKey.digit9,
  ];

  Widget _layout(
    BuildContext context,
    List<AppDestination> items,
    int index,
    AppUser? user,
  ) {
    void go(int i) => context.go(items[i].path);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (width >= Breakpoints.desktop) {
          return Scaffold(
            body: Row(
              children: [
                AppSidebar(
                  items: items,
                  index: index,
                  onSelect: go,
                  user: user,
                ),
                Expanded(child: _Body(child: child)),
              ],
            ),
          );
        }
        if (width >= Breakpoints.tablet) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: go,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  indicatorColor: BrandColors.amber,
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        BrandMark(size: 28),
                        SizedBox(height: 8),
                        NotificationBell(),
                      ],
                    ),
                  ),
                  destinations: [
                    for (final d in items)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(
                          d.selectedIcon,
                          color: BrandColors.ink,
                        ),
                        label: Text(d.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _Body(child: child)),
              ],
            ),
          );
        }
        return PhoneScaffold(items: items, index: index, child: child);
      },
    );
  }
}

/// Pages place themselves (see PageScaffold), so the body stays plain.
class _Body extends StatelessWidget {
  const _Body({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(child: child);
}
