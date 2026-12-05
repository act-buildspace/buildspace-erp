import '../auth/app_user.dart';

/// Things a person may be allowed to do. The role table below is checked
/// against `access-matrix.json`, which the Firestore rules tests also use.
enum Capability {
  viewHome,
  viewInventory,
  viewProjects,
  viewRequests,
  viewReports,
  viewBilling,
  viewAdmin,
  createRequest,
  writeReport,
  manageProject,
  approveRequest,
  draftBill,
  manageUsers,
  adjustStock,
  issueBill,
  markBillPaid,
}

const _member = {
  Capability.viewHome,
  Capability.viewInventory,
  Capability.viewProjects,
  Capability.viewRequests,
  Capability.viewReports,
  Capability.createRequest,
  Capability.writeReport,
};

const _lead = {
  ..._member,
  Capability.viewBilling,
  Capability.manageProject,
  Capability.approveRequest,
  Capability.draftBill,
};

const _admin = {
  ..._lead,
  Capability.viewAdmin,
  Capability.manageUsers,
  Capability.adjustStock,
  Capability.issueBill,
  Capability.markBillPaid,
};

/// The one place that answers "may this role do that?".
class Access {
  const Access._();

  static const Map<Role, Set<Capability>> table = {
    Role.pending: {},
    Role.member: _member,
    Role.lead: _lead,
    Role.admin: _admin,
  };

  static bool can(Role role, Capability capability) =>
      table[role]!.contains(capability);
}
