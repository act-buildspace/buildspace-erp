import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/bill_repository.dart' show BillFailure;
import '../domain/billing_settings.dart';
import '../domain/billing_settings_repository.dart';

/// `settings/billing`: text details and the small images, as base64.
class FirebaseBillingSettingsRepository implements BillingSettingsRepository {
  FirebaseBillingSettingsRepository({FirebaseFirestore? firestore})
    : _doc = (firestore ?? FirebaseFirestore.instance)
          .collection('settings')
          .doc('billing');

  final DocumentReference<Map<String, dynamic>> _doc;

  @override
  Stream<BillingSettings> watch() => _doc.snapshots().map((snap) {
    final d = snap.data() ?? const <String, dynamic>{};
    Uint8List? image(String key) {
      final raw = d[key] as String?;
      return raw == null || raw.isEmpty ? null : base64Decode(raw);
    }

    return BillingSettings(
      signatoryName: (d['signatoryName'] as String?) ?? '',
      signatoryDesignation: (d['signatoryDesignation'] as String?) ?? '',
      bankDetails: (d['bankDetails'] as String?) ?? '',
      upiId: (d['upiId'] as String?) ?? '',
      signature: image('signature'),
      seal: image('seal'),
      upiQr: image('upiQr'),
    );
  });

  @override
  Future<void> save(BillingSettings s) async {
    String? encode(Uint8List? b) => b == null ? null : base64Encode(b);
    try {
      await _doc.set({
        'signatoryName': s.signatoryName,
        'signatoryDesignation': s.signatoryDesignation,
        'bankDetails': s.bankDetails,
        'upiId': s.upiId,
        'signature': encode(s.signature),
        'seal': encode(s.seal),
        'upiQr': encode(s.upiQr),
      });
    } on FirebaseException catch (e) {
      throw BillFailure(
        e.code == 'permission-denied'
            ? 'Only an admin can change billing settings.'
            : 'Could not save the settings. Try again.',
      );
    }
  }
}
