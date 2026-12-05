import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/providers.dart';
import '../shared/widgets/brand_logo.dart';
import '../features/notifications/presentation/notification_bell.dart';
import 'navigation.dart';
import 'theme/theme_mode_controller.dart';

class PhoneScaffold extends ConsumerWidget {
  const PhoneScaffold({
    super.key,
    required this.items,
    required this.index,
    required this.child,
  });

  final List<AppDestination> items;
  final int index;
  final Widget child;

  static const _maxBar = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsMore = items.length > _maxBar;
    final barItems = needsMore ? items.take(_maxBar - 1).toList() : items;
    final inMore = needsMore && index >= _maxBar - 1;
    final selected = inMore ? barItems.length : index;

    void onTap(int i) {
      if (needsMore && i == barItems.length) {
        _showMore(context, ref, items.skip(_maxBar - 1).toList());
      } else {
        context.go(items[i].path);
      }
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Align(
          alignment: Alignment.centerLeft,
          child: BrandLogo(height: 22),
        ),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
      body: SafeArea(top: false, child: child),
      bottomNavigationBar: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Padding(
          // Keeps the active pill off the screen edges.
          padding: const EdgeInsets.symmetric(horizontal: 8),
          // Large system fonts would otherwise crowd the five labels.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              selectedIndex: selected,
              onDestinationSelected: onTap,
              destinations: [
                for (final d in barItems)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon),
                    label: d.label,
                  ),
                if (needsMore)
                  const NavigationDestination(
                    icon: Icon(Icons.more_horiz),
                    selectedIcon: Icon(Icons.more_horiz),
                    label: 'More',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMore(
    BuildContext context,
    WidgetRef ref,
    List<AppDestination> extra,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final d in extra)
              ListTile(
                leading: Icon(d.icon),
                title: Text(d.label),
                onTap: () {
                  Navigator.pop(sheetContext);
                  context.go(d.path);
                },
              ),
            Consumer(
              builder: (context, ref, _) {
                final mode = ref.watch(themeModeProvider);
                return ListTile(
                  leading: Icon(mode.icon),
                  title: const Text('Appearance'),
                  trailing: Text(mode.label),
                  onTap: () => ref.read(themeModeProvider.notifier).cycle(),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap: () {
                Navigator.pop(sheetContext);
                ref.read(authRepositoryProvider).signOut();
              },
            ),
          ],
        ),
      ),
    );
  }
}
