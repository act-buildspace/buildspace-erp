import 'package:flutter/material.dart';

import '../../shared/widgets/brand_logo.dart';

/// Shown while the app works out who is signed in, so a signed-in person
/// never sees the Sign in screen flash by.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Semantics(
        label: 'Loading',
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(height: 32),
            SizedBox(height: 24),
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    ),
  );
}
