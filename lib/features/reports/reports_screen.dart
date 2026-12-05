import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_screen.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Reports',
    subtitle: 'Project reports and reviews',
    icon: Icons.description_outlined,
    phase: 'Phase 5',
    highlights: [
      'Write and review project reports',
      'Look back on stock use and requests',
      'Export what funders and the trust ask for',
    ],
  );
}
