import 'dart:async';
import 'dart:io';

import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/desktop_google_sign_in.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PKCE challenge matches the RFC 7636 example', () {
    final p = Pkce.fromVerifier('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk');
    expect(p.challenge, 'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
  });

  test('generated verifier is url-safe and long enough', () {
    final p = Pkce.generate();
    expect(p.verifier.length, greaterThanOrEqualTo(43));
    expect(p.verifier, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
  });

  test('auth url carries PKCE, state and loopback redirect', () {
    final u = DesktopGoogleSignIn.authUrl(
      clientId: 'id',
      redirectUri: 'http://127.0.0.1:5000',
      state: 's',
      challenge: 'c',
    );
    expect(u.host, 'accounts.google.com');
    expect(u.queryParameters['code_challenge_method'], 'S256');
    expect(u.queryParameters['redirect_uri'], 'http://127.0.0.1:5000');
    expect(u.queryParameters['state'], 's');
  });

  test('missing client config gives a clear failure', () {
    expect(
      DesktopGoogleSignIn(clientId: '', clientSecret: '').signIn(),
      throwsA(isA<AuthFailure>()),
    );
  });

  Future<GoogleTokens?> run(Map<String, String> Function(Uri auth) answer) {
    final g = DesktopGoogleSignIn(
      clientId: 'id',
      clientSecret: 'secret',
      timeout: const Duration(seconds: 5),
      openBrowser: (url) async {
        final q = answer(url);
        final back = Uri.parse(
          url.queryParameters['redirect_uri']!,
        ).replace(queryParameters: q);
        // Fire the redirect without awaiting: the server only starts
        // listening after openBrowser returns, as with a real browser.
        final c = HttpClient();
        unawaited(
          c.getUrl(back).then((r) => r.close()).then((r) => r.drain<void>()),
        );
      },
    );
    return g.signIn();
  }

  test('user denying access returns null', () async {
    expect(
      await run(
        (u) => {'error': 'access_denied', 'state': u.queryParameters['state']!},
      ),
      isNull,
    );
  });

  test('wrong state is rejected', () {
    expect(
      run((_) => {'code': 'abc', 'state': 'forged'}),
      throwsA(
        isA<AuthFailure>().having((e) => e.toString(), 'm', contains('match')),
      ),
    );
  });
}
