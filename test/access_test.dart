import 'dart:convert';
import 'dart:io';

import 'package:buildspace_erp/core/access/access.dart';
import 'package:buildspace_erp/core/auth/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Access table matches access-matrix.json', () {
    final json =
        jsonDecode(File('access-matrix.json').readAsStringSync())
            as Map<String, dynamic>;
    for (final role in Role.values) {
      final expected = (json[role.name] as List).cast<String>().toSet();
      final actual = Access.table[role]!.map((c) => c.name).toSet();
      expect(actual, expected, reason: 'role ${role.name}');
    }
  });

  test('pending can do nothing; only admin issues bills', () {
    for (final c in Capability.values) {
      expect(Access.can(Role.pending, c), isFalse);
    }
    expect(Access.can(Role.lead, Capability.draftBill), isTrue);
    expect(Access.can(Role.lead, Capability.issueBill), isFalse);
    expect(Access.can(Role.admin, Capability.issueBill), isTrue);
    expect(Access.can(Role.member, Capability.viewBilling), isFalse);
  });
}
