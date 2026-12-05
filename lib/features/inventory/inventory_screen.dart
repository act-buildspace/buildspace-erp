import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_screen.dart';

class InventoryScreen extends StatelessWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Inventory',
    subtitle: 'Components by ID, name, category and count',
    icon: Icons.inventory_2_outlined,
    phase: 'Phase 1',
    highlights: [
      'See every component by ID, name, category and count',
      'Track stock with a ledger: received, reserved, issued, returned',
      'Get a low-stock flag before a project runs short',
    ],
  );
}
