import 'dart:typed_data';

/// Trust details printed on every bill. Edited by an admin; the images are
/// small (under 200 KB) and stored with the settings document.
class BillingSettings {
  const BillingSettings({
    this.signatoryName = '',
    this.signatoryDesignation = '',
    this.bankDetails = '',
    this.upiId = '',
    this.signature,
    this.seal,
    this.upiQr,
  });

  final String signatoryName;
  final String signatoryDesignation;

  /// Free text, one line per detail (account name, number, IFSC, branch).
  final String bankDetails;
  final String upiId;
  final Uint8List? signature;
  final Uint8List? seal;
  final Uint8List? upiQr;

  static const trustName = 'Akanksha Charitable Trust';
  static const centreName = 'BuildSpace Robotics Center';

  bool get isComplete =>
      signatoryName.isNotEmpty && bankDetails.isNotEmpty && upiId.isNotEmpty;

  /// The trust's own details from the bill template, used wherever the admin
  /// has not entered something yet. Images are filled in by the app.
  static const templateDefaults = BillingSettings(
    signatoryName: 'Dr. Shreesha Bhat',
    signatoryDesignation: 'Managing Trustee',
    bankDetails:
        'Account Name: Akanksha Charitable Trust\n'
        'Bank Name: Karnataka Bank Limited\n'
        'Branch Address: RASHEED MANZIL MAIN ROAD, KABAKA\n'
        'Account Number: 4012500101710201\n'
        'MICR: 575052028\n'
        'IFSC Code: KARB0000401',
    upiId: 'actputtur@kbl',
  );

  /// This settings with every blank value taken from [fallback].
  BillingSettings withDefaults(BillingSettings fallback) => BillingSettings(
    signatoryName: signatoryName.trim().isEmpty
        ? fallback.signatoryName
        : signatoryName,
    signatoryDesignation: signatoryDesignation.trim().isEmpty
        ? fallback.signatoryDesignation
        : signatoryDesignation,
    bankDetails: bankDetails.trim().isEmpty
        ? fallback.bankDetails
        : bankDetails,
    upiId: upiId.trim().isEmpty ? fallback.upiId : upiId,
    signature: signature ?? fallback.signature,
    seal: seal ?? fallback.seal,
    upiQr: upiQr ?? fallback.upiQr,
  );
}
