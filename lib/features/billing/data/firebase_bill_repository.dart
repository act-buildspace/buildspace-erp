import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/bill.dart';
import '../domain/bill_repository.dart';
import '../domain/service_job.dart';

/// Bills in Firestore. There is no server on the Spark plan, so every command
/// is a transaction or batch built here, and firestore.rules re-check it.
class FirebaseBillRepository implements BillRepository {
  FirebaseBillRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _db = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  /// Bill days follow Indian time, whatever the device clock says, so the
  /// number on a bill always matches the rules' view of the day.
  static const _ist = Duration(hours: 5, minutes: 30);

  CollectionReference<Map<String, dynamic>> get _bills =>
      _db.collection('bills');

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw const BillFailure('Sign in again to continue.');
    return uid;
  }

  @override
  Stream<List<Bill>> watchBills() => _bills
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map((snap) => [for (final d in snap.docs) _fromDoc(d)]);

  @override
  Future<String> saveDraft(Bill bill) => _guard(() async {
    final fields = {
      'service': bill.service.name,
      'billTo': bill.billTo.toMap(),
      'deliveredTo': bill.deliveredTo.toMap(),
      'lines': [for (final l in bill.lines) l.toMap()],
      'instructions': bill.instructions,
      'job': bill.job?.toMap(),
    };
    if (bill.id.isEmpty) {
      final ref = _bills.doc();
      await ref.set({
        ...fields,
        'status': 'draft',
        'isPaid': false,
        'localArchived': false,
        'createdBy': _uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    }
    await _bills.doc(bill.id).update(fields);
    return bill.id;
  });

  @override
  Future<void> deleteDraft(String id) => _guard(() => _bills.doc(id).delete());

  @override
  Future<Bill> issue(String id, {DateTime? now}) => _guard(() async {
    final uid = _uid;
    final day = (now ?? DateTime.now()).toUtc().add(_ist);
    final counterRef = _db
        .collection('counters')
        .doc(BillNumber.counterId(day));
    final billRef = _bills.doc(id);

    await _db.runTransaction((tx) async {
      final billSnap = await tx.get(billRef);
      if (!billSnap.exists) {
        throw const BillFailure('That bill no longer exists.');
      }
      final bill = _fromDoc(billSnap);
      if (!bill.isDraft) {
        throw const BillFailure('This bill is already issued.');
      }
      if (bill.problems.isNotEmpty) throw BillFailure(bill.problems.first);

      final counterSnap = await tx.get(counterRef);
      final seq = ((counterSnap.data()?['n'] as num?)?.toInt() ?? 0) + 1;
      final number = BillNumber.format(day, seq);

      tx.set(counterRef, {'n': seq});
      tx.update(billRef, {
        'status': 'issued',
        'number': number,
        'issuedAt': FieldValue.serverTimestamp(),
        'issuedBy': uid,
        'driveStatus': 'pending',
      });
      tx.set(_db.collection('auditLogs').doc(), {
        'action': 'bill.issued',
        'actorUid': uid,
        'billId': id,
        'number': number,
        'at': FieldValue.serverTimestamp(),
      });
    });
    return _fromDoc(await billRef.get());
  });

  @override
  Future<void> setPaid(String id, {required bool paid}) => _guard(
    () => _bills.doc(id).update({
      'isPaid': paid,
      'paidAt': paid ? FieldValue.serverTimestamp() : null,
      'paidBy': paid ? _uid : null,
    }),
  );

  @override
  Future<void> markArchived(
    String id, {
    bool? localArchived,
    String? driveStatus,
    String? driveFileId,
  }) => _guard(
    () => _bills.doc(id).update({
      'localArchived': ?localArchived,
      'driveStatus': ?driveStatus,
      'driveFileId': ?driveFileId,
    }),
  );

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on FirebaseException catch (e) {
      throw BillFailure(switch (e.code) {
        'permission-denied' =>
          'You do not have permission to do that, or the bill has changed.',
        'unavailable' =>
          'You appear to be offline. Check your connection and try again.',
        _ => 'Could not save the bill. Try again.',
      });
    }
  }

  static Bill _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? const <String, dynamic>{};
    DateTime? at(String key) => (d[key] as Timestamp?)?.toDate();
    return Bill(
      id: doc.id,
      status: BillStatus.parse(d['status']),
      service: ServiceKind.parse(d['service']),
      billTo: BillParty.fromMap((d['billTo'] as Map?)?.cast()),
      deliveredTo: BillParty.fromMap((d['deliveredTo'] as Map?)?.cast()),
      lines: [
        for (final l in (d['lines'] as List? ?? const []))
          BillLine.fromMap((l as Map).cast()),
      ],
      instructions: (d['instructions'] as String?) ?? '',
      job: d['job'] is Map
          ? ServiceJob.fromMap(
              ServiceKind.parse(d['service']),
              (d['job'] as Map).cast(),
            )
          : null,
      number: d['number'] as String?,
      isPaid: (d['isPaid'] as bool?) ?? false,
      createdBy: (d['createdBy'] as String?) ?? '',
      createdAt: at('createdAt'),
      issuedAt: at('issuedAt'),
      paidAt: at('paidAt'),
      localArchived: (d['localArchived'] as bool?) ?? false,
      driveStatus: d['driveStatus'] as String?,
      driveFileId: d['driveFileId'] as String?,
    );
  }
}
