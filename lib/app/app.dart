import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_mode_controller.dart';

/// Extra text size for big desktop windows, so content stays easy to read
/// from a normal sitting distance on a large monitor.
double desktopTextBoost(double width) {
  if (width >= 2200) return 1.3;
  if (width >= 1700) return 1.15;
  return 1.0;
}

class BuildSpaceApp extends ConsumerWidget {
  const BuildSpaceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'BuildSpace',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Windows is light only; phones can switch (More > Appearance).
      themeMode: defaultTargetPlatform == TargetPlatform.windows
          ? ThemeMode.light
          : ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final desktop = defaultTargetPlatform == TargetPlatform.windows;
        if (!desktop || child == null) return child ?? const SizedBox.shrink();
        final boost = desktopTextBoost(mq.size.width);
        if (boost == 1.0) return child;
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(mq.textScaler.scale(1) * boost),
          ),
          child: child,
        );
      },
    );
  }
}
