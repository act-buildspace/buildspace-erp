import 'package:flutter/material.dart';

/// Standard page body: a header (title, subtitle, actions) above content,
/// kept in a readable column next to the navigation instead of floating in
/// the middle of a wide window.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.children,
  });

  static const maxContentWidth = 1100.0;

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pad = wide ? 32.0 : 16.0;
    // The column grows with the text size so big monitors are not left empty.
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxContentWidth * scale),
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, wide ? 32 : 20, pad, 32),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: theme.textTheme.headlineSmall,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
              ],
            ),
            SizedBox(height: wide ? 28 : 20),
            ...children,
          ],
        ),
      ),
    );
  }
}
