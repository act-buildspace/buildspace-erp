import 'bill_repository.dart' show BillFailure;
import 'billing_settings.dart';

/// Trust details for the bill. Admin only, both to read and to write.
abstract interface class BillingSettingsRepository {
  Stream<BillingSettings> watch();
  Future<void> save(BillingSettings settings);
}

class UnconfiguredBillingSettingsRepository
    implements BillingSettingsRepository {
  const UnconfiguredBillingSettingsRepository();
  static const _failure = BillFailure('Billing is not connected yet.');

  @override
  Stream<BillingSettings> watch() => Stream.error(_failure);
  @override
  Future<void> save(BillingSettings settings) => Future.error(_failure);
}
