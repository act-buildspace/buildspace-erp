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
}
