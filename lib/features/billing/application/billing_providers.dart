import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/access/access.dart';
import '../../../core/auth/providers.dart';
import '../domain/bill.dart';
import '../domain/bill_repository.dart';

/// Overridden in `main.dart` with the Firebase adapter once Firebase is ready.
final billRepositoryProvider = Provider<BillRepository>(
  (ref) => const UnconfiguredBillRepository(),
);

/// Bills are only readable by project leads and admins, so nobody else opens
/// the stream (and spends reads).
final billsProvider = StreamProvider<List<Bill>>(retry: (_, _) => null, (ref) {
  final role = ref.watch(roleProvider);
  if (!Access.can(role, Capability.viewBilling)) return Stream.value(const []);
  return ref.watch(billRepositoryProvider).watchBills();
});

final billProvider = Provider.family<Bill?, String>((ref, id) {
  final bills = ref.watch(billsProvider).value ?? const <Bill>[];
  for (final b in bills) {
    if (b.id == id) return b;
  }
  return null;
});

/// Issued bills not marked paid, for the Home stat. Null until bills load.
final unpaidBillCountProvider = Provider<int?>((ref) {
  final bills = ref.watch(billsProvider).value;
  return bills?.where((b) => b.isUnpaid).length;
});

/// Total still owed on issued bills, in paise.
final unpaidBillTotalProvider = Provider<int?>((ref) {
  final bills = ref.watch(billsProvider).value;
  if (bills == null) return null;
  return bills
      .where((b) => b.isUnpaid)
      .fold<int>(0, (s, b) => s + b.totalPaise);
});

/// What a person is allowed to do with bills, from the Access table.
class BillingPermissions {
  const BillingPermissions({required this.canIssue, required this.canMarkPaid});
  final bool canIssue;
  final bool canMarkPaid;
}

final billingPermissionsProvider = Provider<BillingPermissions>((ref) {
  final role = ref.watch(roleProvider);
  return BillingPermissions(
    canIssue: Access.can(role, Capability.issueBill),
    canMarkPaid: Access.can(role, Capability.markBillPaid),
  );
});
