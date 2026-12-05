import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'auth_repository.dart';

/// Tokens from a finished desktop Google sign-in.
class GoogleTokens {
  const GoogleTokens({
    required this.idToken,
    this.accessToken,
    this.expiresIn,
    this.refreshToken,
  });
  final String idToken;
  final String? accessToken;

  /// Only present when the sign-in asked for offline access.
  final String? refreshToken;

  /// The email in the id token. Google signed it and we received it directly
  /// over TLS, so it is read here without checking the signature.
  String? get email {
    try {
      final payload = idToken.split('.')[1];
      final json = utf8.decode(base64Url.decode(base64Url.normalize(payload)));
      return (jsonDecode(json) as Map)['email'] as String?;
    } catch (_) {
      return null;
    }
  }

  /// How long [accessToken] stays valid.
  final Duration? expiresIn;
}

/// PKCE pair for one sign-in attempt (RFC 7636, S256).
class Pkce {
  Pkce._(this.verifier, this.challenge);

  factory Pkce.generate([Random? random]) {
    final rnd = random ?? Random.secure();
    final bytes = List<int>.generate(48, (_) => rnd.nextInt(256));
    final verifier = _b64url(bytes);
    return Pkce.fromVerifier(verifier);
  }

  factory Pkce.fromVerifier(String verifier) =>
      Pkce._(verifier, _b64url(sha256.convert(ascii.encode(verifier)).bytes));

  final String verifier;
  final String challenge;

  static String _b64url(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');
}

/// Google sign-in for Windows (and other desktops) where `google_sign_in`
/// has no support: the system browser plus a loopback redirect on
/// 127.0.0.1, as Google recommends for installed apps.
///
/// The Desktop OAuth client id and secret come from `--dart-define`. Google
/// does not treat a desktop client secret as confidential, but it is still
/// kept out of the repository.
class DesktopGoogleSignIn {
  DesktopGoogleSignIn({
    required this.clientId,
    required this.clientSecret,
    this.timeout = const Duration(minutes: 3),
    Future<void> Function(Uri url)? openBrowser,
    HttpClient Function()? httpClient,
  }) : _openBrowser = openBrowser ?? _openInSystemBrowser,
       _httpClient = httpClient ?? HttpClient.new;

  static const configuredClientId = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_ID',
  );
  static const configuredClientSecret = String.fromEnvironment(
    'GOOGLE_DESKTOP_CLIENT_SECRET',
  );

  final String clientId;
  final String clientSecret;
  final Duration timeout;
  final Future<void> Function(Uri url) _openBrowser;
  final HttpClient Function() _httpClient;

  static const signInScopes = 'openid email profile';

  static Uri authUrl({
    required String clientId,
    required String redirectUri,
    required String state,
    required String challenge,
    String scopes = signInScopes,
    String? loginHint,
    bool offline = false,
  }) => Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
    'client_id': clientId,
    'redirect_uri': redirectUri,
    'response_type': 'code',
    'scope': scopes,
    'code_challenge': challenge,
    'code_challenge_method': 'S256',
    'state': state,
    'prompt': offline ? 'select_account consent' : 'select_account',
    if (offline) 'access_type': 'offline',
    'login_hint': ?loginHint,
  });

  /// Returns tokens, or null if the person cancelled or closed the browser.
  ///
  /// [scopes] is the space-separated list to ask for; it must include
  /// `openid` so Google returns an id token.
  Future<GoogleTokens?> signIn({
    String scopes = signInScopes,
    String? loginHint,
    bool offline = false,
  }) async {
    if (clientId.isEmpty || clientSecret.isEmpty) {
      throw const AuthFailure(
        'Windows sign-in is not configured. Build with the '
        'GOOGLE_DESKTOP_CLIENT_ID and GOOGLE_DESKTOP_CLIENT_SECRET values.',
      );
    }
    final pkce = Pkce.generate();
    final state = Pkce.generate().verifier;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    try {
      final redirect = 'http://127.0.0.1:${server.port}';
      await _openBrowser(
        authUrl(
          clientId: clientId,
          redirectUri: redirect,
          state: state,
          challenge: pkce.challenge,
          scopes: scopes,
          loginHint: loginHint,
          offline: offline,
        ),
      );
      final code = await _waitForCode(server, state);
      if (code == null) return null;
      return await _exchange(code, pkce.verifier, redirect);
    } finally {
      await server.close(force: true);
    }
  }

  Future<String?> _waitForCode(HttpServer server, String state) async {
    // Browsers may probe /favicon.ico first; only the redirect carries params.
    await for (final req in server.timeout(
      timeout,
      onTimeout: (sink) => sink.close(),
    )) {
      final q = req.uri.queryParameters;
      if (!q.containsKey('code') && !q.containsKey('error')) {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        continue;
      }
      final ok = q['state'] == state && q.containsKey('code');
      req.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..write(_page(ok));
      await req.response.close();
      if (q['state'] != state) {
        throw const AuthFailure('Sign-in response did not match. Try again.');
      }
      if (q.containsKey('error')) {
        if (q['error'] == 'access_denied') return null;
        throw AuthFailure('Google sign-in failed: ${q['error']}');
      }
      return q['code'];
    }
    return null;
  }

  Future<GoogleTokens> _exchange(
    String code,
    String verifier,
    String redirect,
  ) async {
    final client = _httpClient();
    try {
      final req = await client.postUrl(
        Uri.https('oauth2.googleapis.com', '/token'),
      );
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      req.write(
        Uri(
          queryParameters: {
            'code': code,
            'client_id': clientId,
            'client_secret': clientSecret,
            'code_verifier': verifier,
            'redirect_uri': redirect,
            'grant_type': 'authorization_code',
          },
        ).query,
      );
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body) as Map<String, dynamic>;
      final idToken = json['id_token'] as String?;
      if (res.statusCode != 200 || idToken == null) {
        throw AuthFailure(
          'Google sign-in failed: ${json['error_description'] ?? json['error'] ?? res.statusCode}',
        );
      }
      return GoogleTokens(
        idToken: idToken,
        accessToken: json['access_token'] as String?,
        refreshToken: json['refresh_token'] as String?,
        expiresIn: json['expires_in'] is num
            ? Duration(seconds: (json['expires_in'] as num).toInt())
            : null,
      );
    } on SocketException {
      throw const AuthFailure('No internet connection. Try again.');
    } finally {
      client.close();
    }
  }

  static String _page(bool ok) =>
      '<!doctype html><meta charset="utf-8"><title>BuildSpace</title>'
      '<body style="font-family:system-ui;text-align:center;margin-top:20vh;'
      'color:#020816"><h2>${ok ? 'Signed in' : 'Sign-in not completed'}</h2>'
      '<p>You can close this tab and return to BuildSpace.</p></body>';

  static Future<void> _openInSystemBrowser(Uri url) async {
    // rundll32 avoids shell quoting problems with the & in OAuth URLs.
    await Process.run('rundll32', ['url.dll,FileProtocolHandler', '$url']);
  }
}
