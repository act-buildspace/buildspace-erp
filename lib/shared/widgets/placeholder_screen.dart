import 'package:flutter/material.dart';

import '../../app/theme/brand_colors.dart';
import 'page_scaffold.dart';

/// Temporary body for modules built in later phases. It says what the
/// section will hold, so the page is never just blank.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.phase,
    this.highlights = const [],
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final String phase;
  final List<String> highlights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return PageScaffold(
      title: title,
      subtitle: subtitle,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: BrandColors.amberTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: BrandColors.amberText),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Coming in $phase',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'This section is already set up and limited by '
                            'role. Its screens are built in a later phase.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (highlights.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'What you will do here',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  for (final h in highlights)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              Icons.check,
                              size: 16,
                              color: BrandColors.amberText,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(h)),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
