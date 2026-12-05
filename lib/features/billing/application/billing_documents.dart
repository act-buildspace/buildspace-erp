import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/auth/desktop_google_sign_in.dart';
import '../data/bill_document.dart';
import '../data/drive/desktop_drive_authorizer.dart';
import '../data/drive/drive_bill_archive.dart';
import '../data/drive/google_drive_client.dart';
import '../data/drive/mobile_drive_authorizer.dart';
import '../data/local_folder_archive.dart';
import '../domain/bill.dart';
import '../domain/bill_archive.dart';
import '../domain/bill_repository.dart';
import '../domain/billing_settings.dart';
import '../domain/billing_settings_repository.dart';
import '../domain/drive_client.dart';
import '../domain/drive_status.dart';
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

/// The Drive copy goes to the admin's own Drive. Android uses Google Play
/// services; Windows uses the browser sign-in. Tests override this.
final driveArchiveProvider = Provider<BillArchive>((ref) {
  final mobile =
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  final DriveAuthorizer authorizer = mobile
      ? MobileDriveAuthorizer()
      : DesktopDriveAuthorizer(
          DesktopGoogleSignIn(
            clientId: DesktopGoogleSignIn.configuredClientId,
            clientSecret: DesktopGoogleSignIn.configuredClientSecret,
          ),
        );
  return DriveBillArchive(GoogleDriveClient(authorizer));
});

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

  /// Saves the PDF on this device and in Drive, and records both on the bill.
  /// A failure never undoes the bill: it stays issued and shows what is
  /// missing with a way to try again. The Drive copy is tried even when the
  /// local one fails, and the other way round.
  Future<ArchiveOutcome> archive(Bill bill) async {
    final pdf = await render(bill);
    ArchiveResult? local;
    Object? localError;
    try {
      local = await _ref.read(billArchiveProvider).save(bill, pdf);
      await _ref
          .read(billRepositoryProvider)
          .markArchived(bill.id, localArchived: true);
    } catch (e) {
      localError = e;
    }
    final driveError = await _tryDrive(bill, pdf);
    return ArchiveOutcome(
      local: local,
      localError: localError,
      driveError: driveError,
    );
  }

  /// Uploads the Drive copy again. Throws when it fails, after recording that.
  Future<ArchiveResult> uploadToDrive(Bill bill) async {
    final pdf = await render(bill);
    final problem = await _tryDrive(bill, pdf);
    if (problem != null) throw DriveFailure(problem);
    return ArchiveResult(path: 'Google Drive');
  }

  /// Returns null on success, otherwise what to tell the admin.
  Future<String?> _tryDrive(Bill bill, Uint8List pdf) async {
    final repo = _ref.read(billRepositoryProvider);
    try {
      final saved = await _ref.read(driveArchiveProvider).save(bill, pdf);
      await repo.markArchived(
        bill.id,
        driveStatus: DriveStatus.uploaded.name,
        driveFileId: saved.fileId,
      );
      return null;
    } catch (e) {
      try {
        await repo.markArchived(bill.id, driveStatus: DriveStatus.failed.name);
      } catch (_) {
        // The status is only a hint; the next retry corrects it.
      }
      return e is DriveFailure
          ? e.message
          : 'The PDF could not be uploaded to Google Drive.';
    }
  }
}

/// What happened to the two copies of an issued bill's PDF.
class ArchiveOutcome {
  const ArchiveOutcome({this.local, this.localError, this.driveError});

  final ArchiveResult? local;
  final Object? localError;

  /// Null when the Drive copy was uploaded.
  final String? driveError;

  bool get complete => localError == null && driveError == null;

  /// One sentence for the snackbar, for example after issuing.
  String get summary {
    final parts = [
      if (local != null) 'PDF saved to ${local!.path}.',
      if (localError != null) archiveFailureMessage(localError!),
      if (driveError == null) 'Copied to Google Drive.' else driveError!,
    ];
    return parts.join(' ');
  }
}

final billDocumentsProvider = Provider<BillDocuments>(BillDocuments.new);

/// Wording for an archive failure.
String archiveFailureMessage(Object error) => error is BillFailure
    ? error.message
    : 'The PDF could not be saved on this device.';
