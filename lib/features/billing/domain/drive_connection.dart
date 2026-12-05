/// The trust's Drive account, connected once. Every admin's app uploads with
/// it, so a bill lands in the same Drive whoever issues it.
class DriveConnection {
  const DriveConnection({required this.email, required this.refreshToken});

  final String email;

  /// Lets the app ask Google for short-lived tokens. Limited to files this
  /// app created, because the scope is `drive.file`.
  final String refreshToken;
}

/// Admin only, both to read and to write.
abstract interface class DriveConnectionStore {
  Stream<DriveConnection?> watch();
  Future<DriveConnection?> read();
  Future<void> save(DriveConnection connection);
}

class UnconnectedDriveStore implements DriveConnectionStore {
  const UnconnectedDriveStore();
  @override
  Stream<DriveConnection?> watch() => Stream.value(null);
  @override
  Future<DriveConnection?> read() async => null;
  @override
  Future<void> save(DriveConnection connection) => Future.error(
    StateError('Drive connection storage is not available yet.'),
  );
}
