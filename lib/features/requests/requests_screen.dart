import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_screen.dart';

class RequestsScreen extends StatelessWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Requests',
    subtitle: 'Project component and replenishment requests',
    icon: Icons.shopping_cart_outlined,
    phase: 'Phase 3',
    highlights: [
      'Ask for components for a project, or replenish stock',
      'Leads approve; stock is reserved on approval',
      'Follow each request from submitted to handed over',
    ],
  );
}
