import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/brand_colors.dart';
import 'home_stats.dart';

/// A titled working panel on Home. One border, no nested cards.
class HomePanel extends StatelessWidget {
  const HomePanel({
    super.key,
    required this.title,
    required this.child,
    this.actionLabel,
    this.actionPath,
  });

  final String title;
  final Widget child;
  final String? actionLabel;
  final String? actionPath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                ),
                if (actionLabel != null && actionPath != null)
                  TextButton(
                    onPressed: () => context.go(actionPath!),
                    child: Text(actionLabel!),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Empty state that says what will appear and what to do about it.
class PanelEmpty extends StatelessWidget {
  const PanelEmpty({
    super.key,
    required this.icon,
    required this.message,
    this.hint,
  });

  final IconData icon;
  final String message;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: dark ? BrandColors.amber : muted),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: theme.textTheme.bodyLarge),
                if (hint != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    hint!,
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QuickAction {
  const QuickAction(this.label, this.icon, this.path, {this.badge});
  final String label;
  final IconData icon;
  final String path;
  final int? badge;
}

/// Big, labelled buttons for the jobs people do most.
class QuickActionsPanel extends StatelessWidget {
  const QuickActionsPanel({super.key, required this.actions});
  final List<QuickAction> actions;

  @override
  Widget build(BuildContext context) {
    return HomePanel(
      title: 'Quick actions',
      child: Column(
        children: [
          for (final a in actions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.go(a.path),
                  icon: Icon(a.icon, size: 20),
                  label: Row(
                    children: [
                      Expanded(child: Text(a.label)),
                      if (a.badge != null && a.badge! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: BrandColors.amber,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${a.badge}',
                            style: const TextStyle(
                              color: BrandColors.ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A stat on Home: the count, what it counts, and a way in. The phone layout
/// makes the whole card the target; the desktop layout adds an Open button.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.stat,
    required this.value,
    this.compact = false,
  });

  final HomeStat stat;
  final int? value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? BrandColors.amber : BrandColors.amberText;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
    final muted = theme.colorScheme.onSurfaceVariant;
    final chip = Container(
      width: (compact ? 36 : 44) * scale,
      height: (compact ? 36 : 44) * scale,
      decoration: BoxDecoration(
        color: dark
            ? BrandColors.amber.withValues(alpha: 0.16)
            : BrandColors.amberTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(stat.icon, color: accent, size: (compact ? 20 : 24) * scale),
    );
    final number = Semantics(
      label: value == null ? '${stat.label}: not available yet' : null,
      child: Text(
        value?.toString() ?? '—',
        style: theme.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final body = Padding(
      padding: EdgeInsets.all(compact ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              chip,
              const Spacer(),
              if (compact) Icon(Icons.arrow_forward, size: 16, color: muted),
            ],
          ),
          SizedBox(height: compact ? 12 : 16),
          number,
          const SizedBox(height: 2),
          Text(stat.label, style: theme.textTheme.titleSmall),
          if (!compact) ...[
            const SizedBox(height: 2),
            Text(
              stat.description,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.go(stat.path),
                icon: Icon(Icons.arrow_forward, size: 18 * scale),
                iconAlignment: IconAlignment.end,
                label: const Text('Open'),
              ),
            ),
          ],
        ],
      ),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: compact
          ? InkWell(onTap: () => context.go(stat.path), child: body)
          : body,
    );
  }
}

/// Icon buttons for the jobs done most, kept in the first screenful on a
/// phone so nobody scrolls to reach them.
class QuickActionStrip extends StatelessWidget {
  const QuickActionStrip({super.key, required this.actions});
  final List<QuickAction> actions;

  /// Multi-word labels break after the first words, so every label has the
  /// same narrow width and the gaps between icons look even.
  static String _twoLines(String label) {
    final i = label.lastIndexOf(' ');
    return i < 0
        ? label
        : '${label.substring(0, i)}\n${label.substring(i + 1)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final a in actions)
          Expanded(
            child: Semantics(
              button: true,
              label: a.badge != null && a.badge! > 0
                  ? '${a.label}, ${a.badge} waiting'
                  : a.label,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.go(a.path),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Badge(
                          isLabelVisible: a.badge != null && a.badge! > 0,
                          label: Text('${a.badge}'),
                          backgroundColor: BrandColors.amber,
                          textColor: BrandColors.ink,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                            child: Icon(a.icon, size: 24),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _twoLines(a.label),
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
