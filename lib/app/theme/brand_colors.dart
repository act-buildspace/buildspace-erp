import 'package:flutter/material.dart';

/// Brand tokens sampled from the BuildSpace and Akanksha logo files.
class BrandColors {
  const BrandColors._();

  /// BuildSpace logo squares (sampled `#F8B42D`).
  static const amber = Color(0xFFF8B42D);
  static const amberDeep = Color(0xFFE8961A);
  static const amberTint = Color(0xFFFDF1D6);
  static const amberText = Color(0xFF7A4E06);

  /// Akanksha wordmark ink (sampled `#020816`).
  static const ink = Color(0xFF020816);
  static const inkSoft = Color(0xFF1A1D24);
  static const inkPanel = Color(0xFF12151C);

  static const paper = Color(0xFFF6F4EF);
  static const paperDeep = Color(0xFFEEEBE4);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE6E3DC);
  static const borderStrong = Color(0xFFD9D5CC);

  /// Secondary text. 5.8:1 on paper, 6.7:1 on white (WCAG AA needs 4.5).
  static const textSecondary = Color(0xFF5A5F6B);
  static const muted = textSecondary;

  static const successBg = Color(0xFFE7F3DD);
  static const successText = Color(0xFF2B5410);
  static const dangerBg = Color(0xFFFBE7E4);
  static const dangerText = Color(0xFF8A2418);
  static const neutralBg = Color(0xFFECEAE4);
  static const neutralText = Color(0xFF4A4E57);
}
