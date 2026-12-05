import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../billing/application/billing_providers.dart';

/// The counts shown on Home. A null count means its module is not live yet,
/// so the card shows a dash rather than an invented zero.
enum HomeStat {
  tasks('My tasks', 'Cards assigned to you', Icons.task_alt, '/projects'),
  requests(
    'Open requests',
    'Waiting for a decision',
    Icons.shopping_cart_outlined,
    '/requests',
  ),
  lowStock(
    'Low stock',
    'Components running short',
    Icons.warning_amber_outlined,
    '/inventory',
  ),
  unpaidBills(
    'Unpaid bills',
    'Issued but not marked paid',
    Icons.receipt_long_outlined,
    '/billing',
  );

  const HomeStat(this.label, this.description, this.icon, this.path);
  final String label;
  final String description;
  final IconData icon;
  final String path;
}

/// Each module adds its count as it lands (inventory gives lowStock, requests
/// gives requests, and so on).
final homeStatsProvider = Provider<Map<HomeStat, int?>>(
  (ref) => {
    for (final s in HomeStat.values) s: null,
    HomeStat.unpaidBills: ref.watch(unpaidBillCountProvider),
  },
);
