import 'dart:convert';
import 'dart:io';

import '../../domain/drive_client.dart';
import '../../domain/drive_connection.dart';

/// Turns the trust account's stored refresh token into short-lived access
/// tokens, on any platform and for any admin. No sign-in appears.
class StoredTokenAuthorizer implements DriveAuthorizer {
  StoredTokenAuthorizer(
    this._store, {
    required this.clientId,
    required this.clientSecret,
    Uri? tokenUrl,
    HttpClient Function()? httpClient,
    DateTime Function()? now,
  }) : _tokenUrl = tokenUrl ?? Uri.https('oauth2.googleapis.com', '/token'),
       _httpClient = httpClient ?? HttpClient.new,
       _now = now ?? DateTime.now;

  final DriveConnectionStore _store;
  final String clientId;
  final String clientSecret;
  final Uri _tokenUrl;
  final HttpClient Function() _httpClient;
  final DateTime Function() _now;

  String? _token;
  String? _forRefreshToken;
  DateTime _expires = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<String> accessToken() async {
    if (clientId.isEmpty || clientSecret.isEmpty) {
      throw const DriveFailure(
        'This build has no Google client settings. Build with the '
        'GOOGLE_DESKTOP_CLIENT_ID and GOOGLE_DESKTOP_CLIENT_SECRET values.',
      );
    }
    final DriveConnection? connection;
    try {
      connection = await _store.read();
    } catch (_) {
      throw const DriveFailure('Could not read the Google Drive connection.');
    }
    if (connection == null) throw const DriveFailure(driveNotConnectedMessage);
    final cached = _token;
    if (cached != null &&
        _forRefreshToken == connection.refreshToken &&
        _now().isBefore(_expires)) {
      return cached;
    }
    return _refresh(connection.refreshToken);
  }

  Future<String> _refresh(String refreshToken) async {
    final client = _httpClient();
    try {
      final req = await client.postUrl(_tokenUrl);
      req.headers.contentType = ContentType(
        'application',
        'x-www-form-urlencoded',
      );
      req.write(
        Uri(
          queryParameters: {
            'client_id': clientId,
            'client_secret': clientSecret,
            'refresh_token': refreshToken,
            'grant_type': 'refresh_token',
          },
        ).query,
      );
      final res = await req.close();
      final json =
          jsonDecode(await res.transform(utf8.decoder).join())
              as Map<String, dynamic>;
      final token = json['access_token'] as String?;
      if (res.statusCode != 200 || token == null) {
        throw DriveFailure(
          json['error'] == 'invalid_grant'
              ? 'The Google Drive connection has expired. '
                    'Connect it again in Bill settings on Windows.'
              : 'Google Drive sign-in failed (${res.statusCode}).',
        );
      }
      final seconds = (json['expires_in'] as num?)?.toInt() ?? 3600;
      _token = token;
      _forRefreshToken = refreshToken;
      // Renew a minute early so a token never runs out mid-upload.
      _expires = _now().add(Duration(seconds: seconds - 60));
      return token;
    } on SocketException {
      throw const DriveFailure('No internet connection. Try again.');
    } finally {
      client.close();
    }
  }
}
