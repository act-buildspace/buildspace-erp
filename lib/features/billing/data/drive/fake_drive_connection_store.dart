import 'dart:async';

import '../../domain/drive_connection.dart';

class FakeDriveConnectionStore implements DriveConnectionStore {
  FakeDriveConnectionStore([this._connection]);

  DriveConnection? _connection;
  final _changes = StreamController<DriveConnection?>.broadcast();

  @override
  Stream<DriveConnection?> watch() async* {
    yield _connection;
    yield* _changes.stream;
  }

  @override
  Future<DriveConnection?> read() async => _connection;

  @override
  Future<void> save(DriveConnection connection) async {
    _connection = connection;
    _changes.add(connection);
  }
}
