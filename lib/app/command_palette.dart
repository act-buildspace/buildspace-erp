import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'navigation.dart';

/// Ctrl+K: type to jump to a page. Arrow keys and Enter work.
Future<void> showCommandPalette(
  BuildContext context,
  List<AppDestination> items,
) => showDialog<void>(
  context: context,
  builder: (_) => _Palette(items: items, router: GoRouter.of(context)),
);

class _Palette extends StatefulWidget {
  const _Palette({required this.items, required this.router});
  final List<AppDestination> items;
  final GoRouter router;

  @override
  State<_Palette> createState() => _PaletteState();
}

class _PaletteState extends State<_Palette> {
  String _query = '';
  int _selected = 0;

  List<AppDestination> get _matches => widget.items
      .where((d) => d.label.toLowerCase().contains(_query.toLowerCase()))
      .toList();

  void _open(AppDestination d) {
    Navigator.of(context).pop();
    widget.router.go(d.path);
  }

  void _move(int delta) {
    final n = _matches.length;
    if (n == 0) return;
    setState(() => _selected = (_selected + delta + n) % n);
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    final theme = Theme.of(context);
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(top: 96, left: 24, right: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Go to a page',
                    prefixIcon: Icon(Icons.search, size: 20),
                  ),
                  onChanged: (v) => setState(() {
                    _query = v;
                    _selected = 0;
                  }),
                  onSubmitted: (_) {
                    if (matches.isNotEmpty) _open(matches[_selected]);
                  },
                ),
              ),
              if (matches.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  child: Text(
                    'No page matches "$_query".',
                    style: TextStyle(color: theme.hintColor),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 8),
                    children: [
                      for (var i = 0; i < matches.length; i++)
                        ListTile(
                          dense: true,
                          selected: i == _selected,
                          selectedTileColor: theme.colorScheme.surfaceContainer,
                          leading: Icon(matches[i].icon, size: 20),
                          title: Text(matches[i].label),
                          onTap: () => _open(matches[i]),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
