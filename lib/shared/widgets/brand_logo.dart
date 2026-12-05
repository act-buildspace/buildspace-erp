import 'package:flutter/material.dart';

import '../../app/theme/brand_colors.dart';

/// The BuildSpace wordmark. Uses the white variant on dark backgrounds.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 28, this.onDark = false});

  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final dark = onDark || Theme.of(context).brightness == Brightness.dark;
    return Image.asset(
      dark
          ? 'assets/brand/buildspace_logo_white.png'
          : 'assets/brand/buildspace_logo.png',
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'BuildSpace',
    );
  }
}

/// Three rising amber squares from the logo, used as a compact mark.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    final s = size / 4;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned(left: 0, bottom: 0, child: _sq(s)),
          Positioned(left: s * 1.5, bottom: s * 1.5, child: _sq(s)),
          Positioned(left: s * 3, bottom: s * 3, child: _sq(s)),
        ],
      ),
    );
  }

  Widget _sq(double s) =>
      Container(width: s, height: s, color: BrandColors.amber);
}
