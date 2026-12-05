import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:buildspace_erp/features/billing/application/billing_documents.dart';
import 'package:buildspace_erp/core/auth/desktop_google_sign_in.dart';
import 'package:buildspace_erp/features/billing/application/billing_providers.dart';
import 'package:buildspace_erp/features/billing/application/drive_providers.dart';
import 'package:buildspace_erp/features/billing/data/drive/drive_bill_archive.dart';
import 'package:buildspace_erp/features/billing/data/drive/fake_drive_connection_store.dart';
import 'package:buildspace_erp/features/billing/data/drive/stored_token_authorizer.dart';
import 'package:buildspace_erp/features/billing/data/drive/fake_drive_bill_archive.dart';
import 'package:buildspace_erp/features/billing/data/drive/google_drive_client.dart';
import 'package:buildspace_erp/features/billing/data/fake_bill_repository.dart';
import 'package:buildspace_erp/features/billing/domain/bill.dart';
import 'package:buildspace_erp/features/billing/domain/drive_client.dart';
import 'package:buildspace_erp/features/billing/domain/drive_connection.dart';
import 'package:buildspace_erp/features/billing/domain/drive_status.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Bill _issued({String id = 'b1', String name = 'Asha Rao'}) => Bill(
  id: id,
  status: BillStatus.issued,
  service: ServiceKind.printing3d,
  billTo: BillParty(name: name),
  deliveredTo: BillParty(name: name),
  lines: const [],
  number: '20260926001',
  issuedAt: DateTime(2026, 9, 26),
  driveStatus: 'pending',
);

class _Token implements DriveAuthorizer {
  @override
  Future<String> accessToken() async => 'tok';
}

/// Folders and files as the archive asks for them.
class _MemoryDrive implements DriveClient {
  final folders = <String, String>{};
  final files = <String, Uint8List>{};

  @override
  Future<String> findOrCreateFolder(String name, {String? parentId}) async =>
      folders.putIfAbsent('${parentId ?? 'root'}/$name', () => 'id-$name');

  @override
  Future<String> uploadPdf({
    required String name,
    required String parentId,
    required Uint8List bytes,
  }) async {
    files['$parentId/$name'] = bytes;
    return 'file-$name';
  }
}

class _Docs extends BillDocuments {
  _Docs(super.ref);
  @override
  Future<Uint8List> render(Bill bill) async => Uint8List.fromList([7]);
}

typedef _Request = ({String method, Uri uri, String type, List<int> body});

void main() {
  group('DriveBillArchive', () {
    test('uploads under Bills/year/month as BillNo_Name', () async {
      final drive = _MemoryDrive();
      final result = await DriveBillArchive(
        drive,
      ).save(_issued(), Uint8List.fromList([1, 2]));
      expect(result.path, 'Bills/2026/September/20260926001_Asha-Rao.pdf');
      expect(result.fileId, 'file-20260926001_Asha-Rao.pdf');
      expect(drive.folders.keys, [
        'root/Bills',
        'id-Bills/2026',
        'id-2026/September',
      ]);
      expect(drive.files['id-September/20260926001_Asha-Rao.pdf'], [1, 2]);
    });

    test('the fake twin mirrors the path and can fail', () async {
      final fake = FakeDriveBillArchive();
      final result = await fake.save(_issued(), Uint8List(1));
      expect(result.path, 'Bills/2026/September/20260926001_Asha-Rao.pdf');
      expect(fake.files, contains(result.path));
      fake.failure = const DriveFailure('offline');
      expect(fake.save(_issued(), Uint8List(1)), throwsA(isA<DriveFailure>()));
    });
  });

  group('GoogleDriveClient', () {
    late HttpServer server;
    late List<_Request> seen;
    late Map<String, Object> existing;

    setUp(() async {
      seen = [];
      existing = {};
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        final body = await req.fold<List<int>>([], (a, b) => a..addAll(b));
        seen.add((
          method: req.method,
          uri: req.uri,
          type: req.headers.contentType?.mimeType ?? '',
          body: body,
        ));
        final reply = req.method == 'GET'
            ? {
                'files': existing.isEmpty ? [] : [existing],
              }
            : {'id': 'new-id'};
        req.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(reply));
        await req.response.close();
      });
    });
    tearDown(() => server.close(force: true));

    GoogleDriveClient client() =>
        GoogleDriveClient(_Token(), baseUrl: 'http://127.0.0.1:${server.port}');

    test('creates a folder in My Drive when none is found', () async {
      expect(await client().findOrCreateFolder('Bills'), 'new-id');
      expect(
        seen.first.uri.queryParameters['q'],
        contains("'root' in parents"),
      );
      final create = jsonDecode(utf8.decode(seen.last.body)) as Map;
      expect(create['mimeType'], GoogleDriveClient.folderMime);
      expect(create['parents'], ['root']);
    });

    test('reuses a folder that exists', () async {
      existing = {'id': 'old-id'};
      expect(
        await client().findOrCreateFolder('2026', parentId: 'p'),
        'old-id',
      );
      expect(seen, hasLength(1));
    });

    test('escapes quotes in the name it searches for', () async {
      await client().findOrCreateFolder("O'Neil");
      expect(seen.first.uri.queryParameters['q'], contains(r"O\'Neil"));
    });

    test('uploads a new PDF as multipart with name and parent', () async {
      await client().uploadPdf(
        name: 'a.pdf',
        parentId: 'p',
        bytes: Uint8List.fromList([37, 80]),
      );
      final up = seen.last;
      expect(up.method, 'POST');
      expect(up.type, 'multipart/related');
      final text = latin1.decode(up.body);
      expect(text, contains('"name":"a.pdf"'));
      expect(text, contains('"parents":["p"]'));
    });

    test('replaces a same-named file instead of duplicating it', () async {
      existing = {'id': 'old-id'};
      final id = await client().uploadPdf(
        name: 'a.pdf',
        parentId: 'p',
        bytes: Uint8List.fromList([1]),
      );
      expect(id, 'new-id');
      expect(seen.last.method, 'PATCH');
      expect(seen.last.uri.path, endsWith('/files/old-id'));
    });
  });

  test('the id token email is read, and bad tokens give null', () {
    String jwt(Map<String, Object> claims) =>
        'h.${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '')}.s';
    expect(
      GoogleTokens(idToken: jwt({'email': driveAccountEmail})).email,
      driveAccountEmail,
    );
    expect(const GoogleTokens(idToken: 'garbage').email, isNull);
  });

  group('StoredTokenAuthorizer', () {
    late HttpServer server;
    var tokenCalls = 0;
    late String reply;

    setUp(() async {
      tokenCalls = 0;
      reply = jsonEncode({'access_token': 'at', 'expires_in': 3600});
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((req) async {
        await req.drain<void>();
        tokenCalls++;
        req.response
          ..headers.contentType = ContentType.json
          ..statusCode = reply.contains('invalid_grant') ? 400 : 200
          ..write(reply);
        await req.response.close();
      });
    });
    tearDown(() => server.close(force: true));

    StoredTokenAuthorizer auth(
      DriveConnectionStore store, {
      String id = 'id',
    }) => StoredTokenAuthorizer(
      store,
      clientId: id,
      clientSecret: 'secret',
      tokenUrl: Uri.parse('http://127.0.0.1:${server.port}/token'),
    );

    final connected = DriveConnection(
      email: driveAccountEmail,
      refreshToken: 'rt',
    );

    test('exchanges the stored refresh token and reuses the result', () async {
      final a = auth(FakeDriveConnectionStore(connected));
      expect(await a.accessToken(), 'at');
      expect(await a.accessToken(), 'at');
      expect(tokenCalls, 1);
    });

    test('says so when Drive is not connected', () {
      expect(
        auth(FakeDriveConnectionStore()).accessToken(),
        throwsA(
          isA<DriveFailure>().having(
            (e) => e.message,
            'message',
            driveNotConnectedMessage,
          ),
        ),
      );
    });

    test('explains a revoked connection', () {
      reply = jsonEncode({'error': 'invalid_grant'});
      expect(
        auth(FakeDriveConnectionStore(connected)).accessToken(),
        throwsA(
          isA<DriveFailure>().having(
            (e) => e.message,
            'message',
            contains('expired'),
          ),
        ),
      );
    });

    test('a build without client settings fails readably', () {
      expect(
        auth(FakeDriveConnectionStore(connected), id: '').accessToken(),
        throwsA(isA<DriveFailure>()),
      );
    });
  });

  group('BillDocuments', () {
    late FakeBillRepository repo;
    late FakeDriveBillArchive drive;
    late ProviderContainer container;
    late Bill bill;

    setUp(() {
      bill = _issued();
      repo = FakeBillRepository(seed: [bill]);
      drive = FakeDriveBillArchive();
      container = ProviderContainer(
        overrides: [
          billRepositoryProvider.overrideWithValue(repo),
          // The fake Drive archive doubles as the local copy here.
          billArchiveProvider.overrideWithValue(FakeDriveBillArchive()),
          driveArchiveProvider.overrideWithValue(drive),
          billDocumentsProvider.overrideWith(_Docs.new),
        ],
      );
      addTearDown(container.dispose);
    });

    Future<Bill> current() async => (await repo.watchBills().first).single;

    test('records uploaded and the file id', () async {
      final outcome = await container.read(billDocumentsProvider).archive(bill);
      expect(outcome.complete, isTrue);
      final saved = await current();
      expect(saved.drive, DriveStatus.uploaded);
      expect(saved.driveFileId, startsWith('drive-Bills/2026/September/'));
      expect(saved.localArchived, isTrue);
    });

    test('a Drive failure marks failed but keeps the local copy', () async {
      drive.failure = const DriveFailure('Your Google Drive is full.');
      final outcome = await container.read(billDocumentsProvider).archive(bill);
      expect(outcome.complete, isFalse);
      expect(outcome.summary, contains('Your Google Drive is full.'));
      final saved = await current();
      expect(saved.drive, DriveStatus.failed);
      expect(saved.localArchived, isTrue);
    });

    test('retry uploads again and clears the failure', () async {
      drive.failure = const DriveFailure('offline');
      await container.read(billDocumentsProvider).archive(bill);
      await expectLater(
        container.read(billDocumentsProvider).uploadToDrive(bill),
        throwsA(isA<DriveFailure>()),
      );
      drive.failure = null;
      await container.read(billDocumentsProvider).uploadToDrive(bill);
      expect((await current()).drive, DriveStatus.uploaded);
    });
  });

  test('status parsing: missing is pending, old done is uploaded', () {
    expect(DriveStatus.parse(null), DriveStatus.pending);
    expect(DriveStatus.parse('done'), DriveStatus.uploaded);
    expect(DriveStatus.parse('failed'), DriveStatus.failed);
  });
}
