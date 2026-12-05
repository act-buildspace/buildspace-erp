import 'package:flutter/material.dart';

/// Lays form fields out in equal columns on a wide screen and stacks them on a
/// narrow one.
class FieldGrid extends StatelessWidget {
  const FieldGrid({
    super.key,
    required this.children,
    this.wideColumns = 3,
    this.breakpoint = 640,
    this.gap = 12,
  });

  final List<Widget> children;
  final int wideColumns;

  /// Width from which [wideColumns] columns are used.
  final double breakpoint;
  final double gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final columns = c.maxWidth >= breakpoint ? wideColumns : 1;
      final width = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}
