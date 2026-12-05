import 'dart:typed_data';

import 'package:buildspace_erp/app/app.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:buildspace_erp/core/auth/auth_repository.dart';
import 'package:buildspace_erp/core/auth/providers.dart';
import 'package:buildspace_erp/features/billing/application/billing_documents.dart';
import 'package:buildspace_erp/features/billing/application/billing_providers.dart';
import 'package:buildspace_erp/features/billing/data/fake_billing_settings_repository.dart';
import 'package:buildspace_erp/features/billing/domain/bill_archive.dart';
import 'package:buildspace_erp/features/billing/data/fake_bill_repository.dart';
import 'package:buildspace_erp/features/billing/domain/bill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _Auth implements AuthRepository {
  _Auth(this.role);
  final Role role;
  @override
  Stream<AppUser?> watchUser() => Stream.value(
    AppUser(uid: 'u', email: 'a@b.c', name: 'Asha Rao', role: role),
  );
  @override
  Future<void> signInWithGoogle() async {}
  @override
  Future<void> signOut() async {}
}

class _FakeDocs extends BillDocuments {
  _FakeDocs(super.ref) : _ref = ref;
  final Ref _ref;
  @override
  Future<Uint8List> render(Bill bill) async => Uint8List(4);
  @override
  Future<ArchiveResult> archive(Bill bill) async {
    await _ref
        .read(billRepositoryProvider)
        .markArchived(bill.id, localArchived: true);
    return const ArchiveResult(path: 'Documents/bills/2026/09/x.pdf');
  }
}

Bill _draft(String id, String name) => Bill(
  id: id,
  status: BillStatus.draft,
  service: ServiceKind.printing3d,
  billTo: BillParty(name: name),
  deliveredTo: BillParty(name: name),
  lines: const [
    BillLine(
      description: 'Filament',
      quantity: 42,
      unit: 'gram',
      ratePaise: 200,
    ),
    BillLine(
      description: 'Print time',
      quantity: 3.5,
      unit: 'hour',
      ratePaise: 5000,
    ),
  ],
  createdAt: DateTime(2026, 9, 26),
);

Future<FakeBillRepository> _open(
  WidgetTester t,
  Role role,
  String path, {
  List<Bill> seed = const [],
  Size size = const Size(1400, 1100),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = FakeBillRepository(isAdmin: role.isAdmin, seed: seed);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(_Auth(role)),
        billRepositoryProvider.overrideWithValue(repo),
        billingSettingsRepositoryProvider.overrideWithValue(
          FakeBillingSettingsRepository(),
        ),
        billDocumentsProvider.overrideWith(_FakeDocs.new),
      ],
      child: const BuildSpaceApp(),
    ),
  );
  await t.pumpAndSettle();
  GoRouter.of(t.element(find.byType(Scaffold).first)).go(path);
  await t.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('a lead sees drafts but cannot issue', (t) async {
    await _open(
      t,
      Role.lead,
      '/billing',
      seed: [_draft('d1', 'St Mary School')],
    );
    expect(find.text('St Mary School'), findsOneWidget);
    expect(find.text('Draft a bill'), findsOneWidget);
    await t.tap(find.text('St Mary School'));
    await t.pumpAndSettle();
    expect(find.text('Draft bill'), findsOneWidget);
    expect(find.text('Issue bill'), findsNothing);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('₹259.00'), findsWidgets);
  });

  testWidgets('an admin issues a draft after confirming, then marks it paid', (
    t,
  ) async {
    final repo = await _open(
      t,
      Role.admin,
      '/billing/d1',
      seed: [_draft('d1', 'St Mary School')],
    );
    await t.tap(find.text('Issue bill'));
    await t.pumpAndSettle();
    // Second step: nothing is issued until the dialog is confirmed.
    expect(find.text('Issue this bill to St Mary School?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('Draft bill'), findsOneWidget);

    await t.tap(find.text('Issue bill'));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Issue bill'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Bill 2'), findsWidgets);
    expect(find.textContaining('PDF saved to'), findsOneWidget);
    expect(find.text('PDF copy'), findsOneWidget);
    expect(find.text('Print or save PDF'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);

    await t.tap(find.byType(Switch));
    await t.pumpAndSettle();
    expect(find.text('Paid'), findsOneWidget);
    await repo.setPaid('d1', paid: false);
  });

  testWidgets('the issue dialog warns when bill settings are incomplete', (
    t,
  ) async {
    await _open(
      t,
      Role.admin,
      '/billing/d1',
      seed: [_draft('d1', 'St Mary School')],
    );
    await t.tap(find.text('Issue bill'));
    await t.pumpAndSettle();
    expect(find.textContaining('Bill settings are incomplete'), findsOneWidget);
  });

  testWidgets('only an admin sees the PDF tools and bill settings', (t) async {
    final issued = _draft('i1', 'Asha Rao').copyWith(
      status: BillStatus.issued,
      number: '20260926001',
      issuedAt: DateTime(2026, 9, 26),
    );
    await _open(t, Role.lead, '/billing/i1', seed: [issued]);
    expect(find.text('PDF copy'), findsNothing);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/billing');
    await t.pumpAndSettle();
    expect(find.text('Bill settings'), findsNothing);
  });

  testWidgets('a lead cannot reach the paid switch', (t) async {
    final issued = _draft('i1', 'Asha Rao').copyWith(
      status: BillStatus.issued,
      number: '20260926001',
      issuedAt: DateTime(2026, 9, 26),
    );
    await _open(t, Role.lead, '/billing/i1', seed: [issued]);
    expect(find.text('Bill 20260926001'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('a 3D printing job is billed as one entry with a discount', (
    t,
  ) async {
    await _open(t, Role.lead, '/billing/new');
    expect(find.text('Item 1 description'), findsNothing);
    await t.enterText(
      find.widgetWithText(TextField, 'Name or institution').first,
      'Ravi Kumar',
    );
    await t.enterText(find.widgetWithText(TextField, 'Number of items'), '2');
    await t.enterText(
      find.widgetWithText(TextField, 'Duration per item (hours)'),
      '3.5',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Weight per item (grams)'),
      '42',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Discount on the whole job'),
      '18',
    );
    await t.pumpAndSettle();
    expect(find.textContaining('2 items at ₹250.00 each'), findsOneWidget);
    await t.tap(find.text('Save draft'));
    await t.pumpAndSettle();
    expect(find.text('Draft bill'), findsOneWidget);
    expect(
      find.textContaining('3D printing: 3.5 h print time'),
      findsOneWidget,
    );
    expect(find.text('₹500.00'), findsWidgets);
  });

  testWidgets('project guidance is billed as a single amount, no quantity', (
    t,
  ) async {
    await _open(t, Role.lead, '/billing/new');
    await t.tap(find.byType(DropdownButtonFormField<ServiceKind>));
    await t.pumpAndSettle();
    await t.tap(find.text('Project guidance').last);
    await t.pumpAndSettle();
    expect(find.text('Quantity'), findsNothing);
    await t.enterText(
      find.widgetWithText(TextField, 'Name or institution').first,
      'Ravi Kumar',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Item 1 description'),
      'Robotics project guidance, one month',
    );
    await t.enterText(find.widgetWithText(TextField, 'Amount'), '1500');
    await t.pumpAndSettle();
    expect(find.text('₹1,500.00'), findsWidgets);
    await t.tap(find.text('Save draft'));
    await t.pumpAndSettle();
    expect(find.text('Robotics project guidance, one month'), findsOneWidget);
    expect(find.textContaining('×'), findsNothing);
  });

  testWidgets('a counted item can still have a quantity', (t) async {
    await _open(t, Role.lead, '/billing/new');
    await t.tap(find.byType(DropdownButtonFormField<ServiceKind>));
    await t.pumpAndSettle();
    await t.tap(find.text('Components').last);
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Name or institution').first,
      'Ravi Kumar',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Item 1 description'),
      'Servo motor',
    );
    await t.enterText(find.widgetWithText(TextField, 'Quantity'), '2');
    await t.enterText(find.widgetWithText(TextField, 'Rate'), '150.50');
    await t.pumpAndSettle();
    expect(find.text('₹301.00'), findsWidgets);
  });

  testWidgets('one bill carries a print, an engraving and guidance', (t) async {
    await _open(t, Role.lead, '/billing/new', size: const Size(1400, 3200));
    await t.enterText(
      find.widgetWithText(TextField, 'Name or institution').first,
      'Ravi Kumar',
    );
    // Item 1: 3D print, 1 item, 2 hours, 10 g  -> 100 + 20 = 120.
    await t.enterText(
      find.widgetWithText(TextField, 'Duration per item (hours)'),
      '2',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Weight per item (grams)'),
      '10',
    );

    // Item 2: laser engraving, 1 hour, item cost 150 -> 50 + 150 = 200.
    await t.ensureVisible(find.text('Add item'));
    await t.tap(find.text('Add item'));
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<ServiceKind>).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Laser engraving').last);
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Duration per item (hours)').last,
      '1',
    );
    await t.enterText(
      find.widgetWithText(TextField, 'Cost of each item'),
      '150',
    );

    // Item 3: project guidance, one amount of 1,500.
    await t.ensureVisible(find.text('Add item'));
    await t.tap(find.text('Add item'));
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<ServiceKind>).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Project guidance').last);
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Item 3 description'),
      'Robotics guidance',
    );
    await t.enterText(find.widgetWithText(TextField, 'Amount'), '1500');
    await t.pumpAndSettle();

    // 120 + 200 + 1500 = 1,820 on a single bill.
    expect(find.text('₹1,820.00'), findsWidgets);
    await t.ensureVisible(find.text('Save draft'));
    await t.tap(find.text('Save draft'));
    await t.pumpAndSettle();
    expect(find.text('Draft bill'), findsOneWidget);
    expect(find.textContaining('Several services'), findsOneWidget);
    expect(find.textContaining('3D printing: 2 h print time'), findsOneWidget);
    expect(
      find.textContaining('Laser engraving: 1 h engraving time'),
      findsOneWidget,
    );
    expect(find.text('Robotics guidance'), findsOneWidget);
    expect(find.text('₹1,820.00'), findsWidgets);
  });

  testWidgets('an item can be removed from a mixed bill', (t) async {
    await _open(t, Role.lead, '/billing/new', size: const Size(1400, 3200));
    await t.ensureVisible(find.text('Add item'));
    await t.tap(find.text('Add item'));
    await t.pumpAndSettle();
    expect(find.text('Item 2 is'), findsOneWidget);
    await t.tap(find.byTooltip('Remove item 2'));
    await t.pumpAndSettle();
    expect(find.text('Item 2 is'), findsNothing);
    expect(find.byTooltip('Remove item 1'), findsNothing);
  });

  testWidgets('saving without a name asks for one', (t) async {
    await _open(t, Role.lead, '/billing/new');
    await t.tap(find.text('Save draft'));
    await t.pumpAndSettle();
    expect(find.text('Enter who the bill is for.'), findsOneWidget);
  });

  testWidgets('billing fits a phone without overflow', (t) async {
    await _open(t, Role.admin, '/billing/new', size: const Size(390, 850));
    expect(t.takeException(), isNull);
    GoRouter.of(t.element(find.byType(Scaffold).first)).go('/billing');
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
