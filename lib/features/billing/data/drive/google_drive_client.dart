import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../../domain/drive_client.dart';

/// Google Drive v3 over plain HTTPS. Only touches files this app created,
/// which is all the `drive.file` scope allows.
class GoogleDriveClient implements DriveClient {
  GoogleDriveClient(
    this._auth, {
    this.baseUrl = 'https://www.googleapis.com',
    HttpClient Function()? httpClient,
  }) : _httpClient = httpClient ?? HttpClient.new;

  static const folderMime = 'application/vnd.google-apps.folder';
  static const pdfMime = 'application/pdf';
  static const _boundary = 'buildspace-bill-upload';

  final DriveAuthorizer _auth;
  final String baseUrl;
  final HttpClient Function() _httpClient;

  @override
  Future<String> findOrCreateFolder(String name, {String? parentId}) async {
    final parent = parentId ?? 'root';
    final found = await _find(name, parent, mime: folderMime);
    if (found != null) return found;
    final created = await _send(
      'POST',
      Uri.parse('$baseUrl/drive/v3/files?fields=id'),
      contentType: 'application/json',
      body: utf8.encode(
        jsonEncode({
          'name': name,
          'mimeType': folderMime,
          'parents': [parent],
        }),
      ),
    );
    return created['id'] as String;
  }

  @override
  Future<String> uploadPdf({
    required String name,
    required String parentId,
    required Uint8List bytes,
  }) async {
    final existing = await _find(name, parentId, mime: pdfMime);
    if (existing != null) {
      final updated = await _send(
        'PATCH',
        Uri.parse(
          '$baseUrl/upload/drive/v3/files/$existing'
          '?uploadType=media&fields=id',
        ),
        contentType: pdfMime,
        body: bytes,
      );
      return updated['id'] as String;
    }
    final meta = jsonEncode({
      'name': name,
      'parents': [parentId],
    });
    final body = BytesBuilder()
      ..add(
        utf8.encode(
          '--$_boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n'
          '$meta\r\n--$_boundary\r\nContent-Type: $pdfMime\r\n\r\n',
        ),
      )
      ..add(bytes)
      ..add(utf8.encode('\r\n--$_boundary--'));
    final created = await _send(
      'POST',
      Uri.parse(
        '$baseUrl/upload/drive/v3/files?uploadType=multipart&fields=id',
      ),
      contentType: 'multipart/related; boundary=$_boundary',
      body: body.takeBytes(),
    );
    return created['id'] as String;
  }

  Future<String?> _find(
    String name,
    String parent, {
    required String mime,
  }) async {
    final escaped = name.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
    final query =
        "name = '$escaped' and '$parent' in parents "
        "and mimeType = '$mime' and trashed = false";
    final result = await _send(
      'GET',
      Uri.parse('$baseUrl/drive/v3/files').replace(
        queryParameters: {
          'q': query,
          'fields': 'files(id)',
          'pageSize': '1',
          'spaces': 'drive',
        },
      ),
    );
    final files = result['files'] as List? ?? const [];
    return files.isEmpty ? null : (files.first as Map)['id'] as String;
  }

  Future<Map<String, dynamic>> _send(
    String method,
    Uri uri, {
    String? contentType,
    List<int>? body,
  }) async {
    final token = await _auth.accessToken();
    final client = _httpClient();
    try {
      final req = await client.openUrl(method, uri);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (contentType != null) {
        req.headers.set(HttpHeaders.contentTypeHeader, contentType);
      }
      if (body != null) {
        req.contentLength = body.length;
        req.add(body);
      }
      final res = await req.close();
      final text = await res.transform(utf8.decoder).join();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return text.isEmpty ? {} : jsonDecode(text) as Map<String, dynamic>;
      }
      throw DriveFailure(_explain(res.statusCode, text));
    } on SocketException {
      throw const DriveFailure('No internet connection. Try again.');
    } on HttpException {
      throw const DriveFailure('Google Drive could not be reached.');
    } finally {
      client.close();
    }
  }

  static String _explain(int status, String body) {
    final lower = body.toLowerCase();
    if (status == 401) {
      return 'Google Drive sign-in expired. Try again to sign in.';
    }
    if (lower.contains('accessnotconfigured') ||
        lower.contains('has not been used in project')) {
      return 'The Google Drive API is not turned on for this project.';
    }
    if (status == 403 && lower.contains('storagequotaexceeded')) {
      return 'Your Google Drive is full.';
    }
    if (status == 403) return 'Google Drive refused the upload (403).';
    if (status == 404) return 'A Google Drive folder could not be found.';
    return 'Google Drive returned an error ($status).';
  }
}
