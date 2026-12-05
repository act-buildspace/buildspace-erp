import 'bill.dart';

class BillFailure implements Exception {
  const BillFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Everything the app does with bills. Real adapter: Firestore. Tests use the
/// in-memory fake.
abstract interface class BillRepository {
  /// Newest first.
  Stream<List<Bill>> watchBills();

  /// Creates the draft when [bill.id] is empty, otherwise updates it.
  /// Returns the draft's id. Issued bills can no longer be saved.
  Future<String> saveDraft(Bill bill);

  Future<void> deleteDraft(String id);

  /// Admin only. Allocates the next number for [now]'s day, locks the bill and
  /// returns it as issued.
  Future<Bill> issue(String id, {DateTime? now});

  /// Admin only.
  Future<void> setPaid(String id, {required bool paid});

  /// Admin only. Records where the PDF copies went after issue.
  Future<void> markArchived(
    String id, {
    bool? localArchived,
    String? driveStatus,
    String? driveFileId,
  });
}

class UnconfiguredBillRepository implements BillRepository {
  const UnconfiguredBillRepository();

  static const _failure = BillFailure('Billing is not connected yet.');

  @override
  Stream<List<Bill>> watchBills() => Stream.error(_failure);
  @override
  Future<String> saveDraft(Bill bill) => Future.error(_failure);
  @override
  Future<void> deleteDraft(String id) => Future.error(_failure);
  @override
  Future<Bill> issue(String id, {DateTime? now}) => Future.error(_failure);
  @override
  Future<void> setPaid(String id, {required bool paid}) =>
      Future.error(_failure);
  @override
  Future<void> markArchived(
    String id, {
    bool? localArchived,
    String? driveStatus,
    String? driveFileId,
  }) => Future.error(_failure);
}
