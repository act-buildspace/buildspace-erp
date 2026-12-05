import 'dart:async';

import '../domain/bill.dart';
import '../domain/bill_repository.dart';

/// In-memory repository with the same rules as Firestore: drafts are editable,
/// issued bills are locked, numbers step by one per day.
class FakeBillRepository implements BillRepository {
  FakeBillRepository({
    this.currentUid = 'admin',
    this.isAdmin = true,
    List<Bill> seed = const [],
  }) {
    for (final b in seed) {
      _bills[b.id] = b;
    }
  }

  final String currentUid;
  final bool isAdmin;
  final _bills = <String, Bill>{};
  final _counters = <String, int>{};
  final _controller = StreamController<List<Bill>>.broadcast();
  var _nextId = 1;

  List<Bill> get _sorted {
    final list = _bills.values.toList();
    list.sort(
      (a, b) =>
          (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );
    return list;
  }

  void _emit() => _controller.add(_sorted);

  @override
  Stream<List<Bill>> watchBills() async* {
    yield _sorted;
    yield* _controller.stream;
  }

  @override
  Future<String> saveDraft(Bill bill) async {
    final existing = _bills[bill.id];
    if (existing != null && !existing.isDraft) {
      throw const BillFailure('An issued bill cannot be changed.');
    }
    final id = bill.id.isEmpty ? 'bill-${_nextId++}' : bill.id;
    _bills[id] = Bill(
      id: id,
      status: BillStatus.draft,
      service: bill.service,
      billTo: bill.billTo,
      deliveredTo: bill.deliveredTo,
      lines: bill.lines,
      instructions: bill.instructions,
      job: bill.job,
      createdBy: existing?.createdBy ?? currentUid,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    _emit();
    return id;
  }

  @override
  Future<void> deleteDraft(String id) async {
    final bill = _bills[id];
    if (bill == null) return;
    if (!bill.isDraft) throw const BillFailure('Only drafts can be deleted.');
    _bills.remove(id);
    _emit();
  }

  @override
  Future<Bill> issue(String id, {DateTime? now}) async {
    if (!isAdmin) throw const BillFailure('Only an admin can issue a bill.');
    final bill = _bills[id];
    if (bill == null) throw const BillFailure('That bill no longer exists.');
    if (!bill.isDraft) throw const BillFailure('This bill is already issued.');
    if (bill.problems.isNotEmpty) throw BillFailure(bill.problems.first);
    final when = now ?? DateTime.now();
    final key = BillNumber.counterId(when);
    final seq = (_counters[key] ?? 0) + 1;
    _counters[key] = seq;
    final issued = bill.copyWith(
      status: BillStatus.issued,
      number: BillNumber.format(when, seq),
      issuedAt: when,
      driveStatus: 'pending',
    );
    _bills[id] = issued;
    _emit();
    return issued;
  }

  @override
  Future<void> setPaid(String id, {required bool paid}) async {
    if (!isAdmin) {
      throw const BillFailure('Only an admin can mark a bill paid.');
    }
    final bill = _bills[id];
    if (bill == null || !bill.isIssued) {
      throw const BillFailure('Only issued bills can be marked paid.');
    }
    _bills[id] = bill.copyWith(
      isPaid: paid,
      paidAt: paid ? DateTime.now() : null,
    );
    _emit();
  }

  @override
  Future<void> markArchived(
    String id, {
    bool? localArchived,
    String? driveStatus,
    String? driveFileId,
  }) async {
    final bill = _bills[id];
    if (bill == null) return;
    _bills[id] = bill.copyWith(
      localArchived: localArchived,
      driveStatus: driveStatus,
      driveFileId: driveFileId,
    );
    _emit();
  }
}
