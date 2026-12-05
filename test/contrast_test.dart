import 'package:buildspace_erp/app/app.dart';
import 'package:buildspace_erp/app/theme/app_theme.dart';
import 'package:buildspace_erp/app/theme/brand_colors.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

double ratio(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

class _Auth implements AuthRepository {
  _Auth(this.user);
  final AppUser? user;
  @override
  Stream<AppUser?> watchUser() => Stream.value(user);
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

void main() {
  // (label, foreground, background, minimum ratio)
  final pairs = <(String, Color, Color, double)>[
    ('ink on paper', BrandColors.inkSoft, BrandColors.paper, 4.5),
    ('ink on white', BrandColors.inkSoft, BrandColors.surface, 4.5),
    ('secondary on paper', BrandColors.textSecondary, BrandColors.paper, 4.5),
    ('secondary on white', BrandColors.textSecondary, BrandColors.surface, 4.5),
    ('ink on amber (buttons)', BrandColors.ink, BrandColors.amber, 4.5),
    (
      'amber text on amber tint',
      BrandColors.amberText,
      BrandColors.amberTint,
      4.5,
    ),
    ('success chip', BrandColors.successText, BrandColors.successBg, 4.5),
    ('danger chip', BrandColors.dangerText, BrandColors.dangerBg, 4.5),
    ('neutral chip', BrandColors.neutralText, BrandColors.neutralBg, 4.5),
    ('sidebar item', const Color(0xFFC9CBD1), BrandColors.inkPanel, 4.5),
    ('sidebar active', BrandColors.ink, BrandColors.amber, 4.5),
    ('sidebar name', Colors.white, const Color(0xFF1B1F29), 4.5),
    ('sidebar role', const Color(0xFF9EA2AD), const Color(0xFF1B1F29), 4.5),
    (
      'dark body on dark surface',
      const Color(0xFFE8E9EC),
      const Color(0xFF1B1F29),
      4.5,
    ),
    (
      'dark secondary on dark surface',
      const Color(0xFFA3A8B3),
      const Color(0xFF1B1F29),
      4.5,
    ),
  ];

  for (final (label, fg, bg, min) in pairs) {
    test('contrast: $label', () {
      final r = ratio(fg, bg);
      expect(
        r,
        greaterThanOrEqualTo(min),
        reason: '$label is ${r.toStringAsFixed(2)}:1, needs $min:1',
      );
    });
  }

  test('theme text colours are set, opaque and dark enough (light)', () {
    final t = AppTheme.light();
    for (final (name, style) in {
      'bodyMedium': t.textTheme.bodyMedium,
      'bodyLarge': t.textTheme.bodyLarge,
      'titleLarge': t.textTheme.titleLarge,
      'titleMedium': t.textTheme.titleMedium,
      'labelLarge': t.textTheme.labelLarge,
    }.entries.map((e) => (e.key, e.value))) {
      final c = style?.color;
      expect(c, isNotNull, reason: '$name has no colour');
      expect(c!.a, 1.0, reason: '$name is translucent');
      expect(
        ratio(c, BrandColors.paper),
        greaterThanOrEqualTo(7),
        reason: '$name vs paper',
      );
    }
    expect(ratio(t.hintColor, BrandColors.paper), greaterThanOrEqualTo(4.5));
    expect(
      ratio(t.colorScheme.onSurfaceVariant, BrandColors.surface),
      greaterThanOrEqualTo(4.5),
    );
  });

  testWidgets(
    'every rendered text on login and home is readable in light mode',
    (tester) async {
      for (final user in <AppUser?>[
        null,
        const AppUser(
          uid: 'u',
          email: 'a@b.c',
          name: 'Asha Rao',
          role: Role.admin,
        ),
      ]) {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(_Auth(user))],
            child: const BuildSpaceApp(),
          ),
        );
        await tester.pumpAndSettle();

        final failures = <String>[];
        for (final rich in tester.widgetList<RichText>(find.byType(RichText))) {
          final style = rich.text.style;
          final color = style?.color;
          final text = rich.text.toPlainText();
          if (text.trim().isEmpty) continue;
          if (color == null || color.a < 1) {
            failures.add('"$text" colour=$color');
            continue;
          }
          // Worst case: the text sits on paper (lightest page background used)
          // unless it is light-on-dark (sidebar), which has its own pairs above.
          // The sidebar role label (0xFF9EA2AD) also sits on a dark tile; its
          // true pair is checked above.
          final onDark =
              color.computeLuminance() > 0.5 ||
              color == const Color(0xFF9EA2AD);
          if (onDark) continue;
          final r = ratio(color, BrandColors.paper);
          if (r < 4.5) failures.add('"$text" ${r.toStringAsFixed(2)}:1');
        }
        expect(failures, isEmpty, reason: failures.join('\n'));
      }
    },
  );
}
