/// Where a bill's Google Drive copy stands. Stored on the bill as its name.
enum DriveStatus {
  pending,
  uploaded,
  failed;

  /// Bills issued before Drive existed have no status and count as pending.
  /// `done` is what an earlier version of the rules called uploaded.
  static DriveStatus parse(Object? raw) => switch (raw) {
    'uploaded' || 'done' => DriveStatus.uploaded,
    'failed' => DriveStatus.failed,
    _ => DriveStatus.pending,
  };
}
