import 'package:flutter/material.dart';

import '../../shared/widgets/placeholder_screen.dart';

class BillingScreen extends StatelessWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderScreen(
    title: 'Billing',
    subtitle: 'Bills, customers and service catalog',
    icon: Icons.receipt_long_outlined,
    phase: 'Phase 4',
    highlights: [
      'Issue bills for printing and other services',
      'Save a PDF copy locally and in Google Drive',
      'Mark bills Paid or Not paid (admin only)',
    ],
  );
}
