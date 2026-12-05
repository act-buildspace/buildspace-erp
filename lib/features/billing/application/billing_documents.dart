import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../data/bill_document.dart';
import '../data/local_folder_archive.dart';
import '../domain/bill.dart';
import '../domain/bill_archive.dart';
import '../domain/bill_repository.dart';
import '../domain/billing_settings.dart';
import '../domain/billing_settings_repository.dart';
import 'billing_providers.dart';

/// Overridden in `main.dart` with the Firebase adapter once Firebase is ready.
final billingSettingsRepositoryProvider = Provider<BillingSettingsRepository>(
  (ref) => const UnconfiguredBillingSettingsRepository(),
);

/// The trust's details and images from the bill template. Anything the admin
/// has not changed in Bill settings falls back to these.
final billingDefaultsProvider = FutureProvider<BillingSettings>((ref) async {
  Future<Uint8List> load(String path) async =>
      (await rootBundle.load(path)).buffer.asUint8List();
  const d = BillingSettings.templateDefaults;
  return BillingSettings(
    signatoryName: d.signatoryName,
    signatoryDesignation: d.signatoryDesignation,
    bankDetails: d.bankDetails,
    upiId: d.upiId,
    signature: await load('assets/billing/signature.png'),
    seal: await load('assets/billing/seal.jpg'),
    upiQr: await load('assets/billing/upi_qr.png'),
  );
});

final billingSettingsProvider = StreamProvider<BillingSettings>(
  retry: (_, _) => null,
  (ref) async* {
    final defaults = await ref.watch(billingDefaultsProvider.future);
    yield* ref
        .watch(billingSettingsRepositoryProvider)
        .watch()
        .map((s) => s.withDefaults(defaults));
  },
);

Future<Directory> _documentsFolder() => getApplicationDocumentsDirectory();

final billArchiveProvider = Provider<BillArchive>(
  (ref) => LocalFolderArchive(_documentsFolder),
);

/// Loads the fonts and images the bill template needs. Tests override this.
final billPdfAssetsProvider = Provider<Future<BillPdfAssets>>(
  (ref) => BillPdfAssets.fromBundle(),
);

/// Renders and saves bill PDFs.
class BillDocuments {
  BillDocuments(this._ref);
  final Ref _ref;

  Future<Uint8List> render(Bill bill) async {
    final settings = await _ref.read(billingSettingsProvider.future);
    final assets = await _ref.read(billPdfAssetsProvider);
    return renderBillPdf(bill, settings, assets);
  }

  /// Saves the PDF copy and records that on the bill. A failure here never
  /// undoes the bill: it stays issued and shows "not saved yet" with Retry.
  Future<ArchiveResult> archive(Bill bill) async {
    final pdf = await render(bill);
    final result = await _ref.read(billArchiveProvider).save(bill, pdf);
    await _ref
        .read(billRepositoryProvider)
        .markArchived(bill.id, localArchived: true);
    return result;
  }
}

final billDocumentsProvider = Provider<BillDocuments>(BillDocuments.new);

/// Wording for an archive failure.
String archiveFailureMessage(Object error) => error is BillFailure
    ? error.message
    : 'The PDF could not be saved on this device.';
