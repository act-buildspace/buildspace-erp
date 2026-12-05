import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/app_user.dart';
import '../core/auth/providers.dart';
import '../shared/widgets/brand_logo.dart';
import '../features/notifications/presentation/notification_bell.dart';
import 'command_palette.dart';
import 'navigation.dart';
import 'theme/brand_colors.dart';

const _sidebarText = Color(0xFFC9CBD1);

class AppSidebar extends ConsumerWidget {
  const AppSidebar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelect,
    required this.user,
  });

  final List<AppDestination> items;
  final int index;
  final ValueChanged<int> onSelect;
  final AppUser? user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Grows with the text size so labels never get cramped on big screens.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    return Container(
      width: 232 * scale,
      color: BrandColors.inkPanel,
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 0, 12),
            child: Row(
              children: [
                const BrandLogo(height: 26, onDark: true),
                const Spacer(),
                const NotificationBell(color: _sidebarText),
              ],
            ),
          ),
          _SearchButton(onTap: () => showCommandPalette(context, items)),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Tooltip(
                message: i < 9
                    ? '${items[i].label}  (Alt+${i + 1})'
                    : items[i].label,
                waitDuration: const Duration(milliseconds: 600),
                child: Material(
                  color: i == index ? BrandColors.amber : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    hoverColor: Colors.white.withValues(alpha: 0.08),
                    focusColor: Colors.white.withValues(alpha: 0.14),
                    onTap: () => onSelect(i),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11 * scale,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            i == index ? items[i].selectedIcon : items[i].icon,
                            size: 22 * scale,
                            color: i == index ? BrandColors.ink : _sidebarText,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            items[i].label,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: i == index
                                  ? BrandColors.ink
                                  : _sidebarText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          if (user != null) SidebarUserTile(user: user!),
        ],
      ),
    );
  }
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF1B1F29),
    borderRadius: BorderRadius.circular(8),
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      hoverColor: Colors.white.withValues(alpha: 0.08),
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: _sidebarText),
            SizedBox(width: 10),
            Expanded(
              child: Text('Go to…', style: TextStyle(color: _sidebarText)),
            ),
            Text(
              'Ctrl K',
              style: TextStyle(color: Color(0xFF9EA2AD), fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}

class SidebarUserTile extends ConsumerWidget {
  const SidebarUserTile({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1F29),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: BrandColors.amber,
            foregroundColor: BrandColors.ink,
            child: Text(user.initials, style: const TextStyle(fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  user.effectiveRole.label,
                  style: const TextStyle(
                    color: Color(0xFF9EA2AD),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout, size: 18, color: _sidebarText),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
    );
  }
}
