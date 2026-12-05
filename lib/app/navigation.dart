import 'package:flutter/material.dart';

import '../core/access/access.dart';
import '../core/auth/app_user.dart';

class AppDestination {
  const AppDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.capability,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Capability capability;

  bool allowedFor(Role role) => Access.can(role, capability);
}

/// Single source of truth for navigation and role-based route guards.
const appDestinations = <AppDestination>[
  AppDestination(
    path: '/home',
    label: 'Home',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
    capability: Capability.viewHome,
  ),
  AppDestination(
    path: '/inventory',
    label: 'Inventory',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
    capability: Capability.viewInventory,
  ),
  AppDestination(
    path: '/projects',
    label: 'Projects',
    icon: Icons.view_kanban_outlined,
    selectedIcon: Icons.view_kanban,
    capability: Capability.viewProjects,
  ),
  AppDestination(
    path: '/billing',
    label: 'Billing',
    icon: Icons.receipt_long_outlined,
    selectedIcon: Icons.receipt_long,
    capability: Capability.viewBilling,
  ),
  AppDestination(
    path: '/requests',
    label: 'Requests',
    icon: Icons.shopping_cart_outlined,
    selectedIcon: Icons.shopping_cart,
    capability: Capability.viewRequests,
  ),
  AppDestination(
    path: '/reports',
    label: 'Reports',
    icon: Icons.description_outlined,
    selectedIcon: Icons.description,
    capability: Capability.viewReports,
  ),
  AppDestination(
    path: '/admin',
    label: 'Admin',
    icon: Icons.admin_panel_settings_outlined,
    selectedIcon: Icons.admin_panel_settings,
    capability: Capability.viewAdmin,
  ),
];

List<AppDestination> destinationsFor(Role role) =>
    appDestinations.where((d) => d.allowedFor(role)).toList();
