// Run with: npm --prefix rules-tests install && npm --prefix rules-tests test
// Needs the Firebase CLI and Java (for the Firestore emulator).
const { test, before, after, beforeEach } = require("node:test");
const fs = require("node:fs");
const path = require("node:path");
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const { serverTimestamp } = require("firebase/firestore");

const BOOTSTRAP = "shreekara090604@gmail.com";
let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-buildspace",
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, "..", "firestore.rules"), "utf8"),
    },
  });
});

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await db.doc("users/boss").set({ email: "boss@x.in", name: "Boss", role: "admin", active: true });
    await db.doc("users/m1").set({ email: "m1@x.in", name: "M1", role: "member", active: true });
    await db.doc("users/m2").set({ email: "m2@x.in", name: "M2", role: "member", active: true });
    await db.doc("users/lead1").set({ email: "lead1@x.in", name: "Lead", role: "lead", active: true });
    await db.doc("users/oldboss").set({ email: "old@x.in", name: "Old", role: "admin", active: false });
    await db.doc("auditLogs/a1").set({ action: "x" });
  });
});

after(async () => env.cleanup());

const as = (uid, email, verified = true) =>
  env.authenticatedContext(uid, { email, email_verified: verified }).firestore();

const profile = (email, role = "pending") => ({
  email,
  name: "Someone",
  role,
  active: true,
  createdAt: serverTimestamp(),
});

test("signed-out users read nothing", async () => {
  await assertFails(env.unauthenticatedContext().firestore().doc("users/m1").get());
});

test("a user reads their own profile but not another", async () => {
  await assertSucceeds(as("m1", "m1@x.in").doc("users/m1").get());
  await assertFails(as("m1", "m1@x.in").doc("users/m2").get());
});

test("admin reads any profile; a deactivated admin does not", async () => {
  await assertSucceeds(as("boss", "boss@x.in").doc("users/m2").get());
  await assertFails(as("oldboss", "old@x.in").doc("users/m2").get());
});

test("new user creates their own pending profile", async () => {
  await assertSucceeds(as("n1", "n1@x.in").doc("users/n1").set(profile("n1@x.in")));
});

test("new user cannot create a profile with a higher role", async () => {
  for (const role of ["member", "lead", "admin"]) {
    await assertFails(as("n1", "n1@x.in").doc("users/n1").set(profile("n1@x.in", role)));
  }
});

test("new user cannot create a profile for someone else or a different email", async () => {
  await assertFails(as("n1", "n1@x.in").doc("users/n2").set(profile("n2@x.in")));
  await assertFails(as("n1", "n1@x.in").doc("users/n1").set(profile("other@x.in")));
});

test("profile creation rejects extra fields and a made-up timestamp", async () => {
  await assertFails(as("n1", "n1@x.in").doc("users/n1").set({ ...profile("n1@x.in"), isAdmin: true }));
  await assertFails(as("n1", "n1@x.in").doc("users/n1").set({ ...profile("n1@x.in"), createdAt: new Date(2020, 1, 1) }));
});

test("only the verified bootstrap email may self-create as admin", async () => {
  await assertSucceeds(as("b1", BOOTSTRAP).doc("users/b1").set(profile(BOOTSTRAP, "admin")));
  await assertFails(as("b2", BOOTSTRAP, false).doc("users/b2").set(profile(BOOTSTRAP, "admin")));
  await assertFails(as("n1", "n1@x.in").doc("users/n1").set(profile("n1@x.in", "admin")));
});

test("the developer address is also a bootstrap admin", async () => {
  await assertSucceeds(as("d1", "adithya1489181@gmail.com").doc("users/d1").set(profile("adithya1489181@gmail.com", "admin")));
});

test("a profile cannot be created twice", async () => {
  await assertFails(as("m1", "m1@x.in").doc("users/m1").set(profile("m1@x.in")));
});

test("admin changes another user's role and active flag", async () => {
  const db = as("boss", "boss@x.in");
  await assertSucceeds(db.doc("users/m1").update({ role: "lead" }));
  await assertSucceeds(db.doc("users/m1").update({ active: false }));
});

test("admin cannot change their own role or touch other fields", async () => {
  const db = as("boss", "boss@x.in");
  await assertFails(db.doc("users/boss").update({ role: "member" }));
  await assertFails(db.doc("users/m1").update({ email: "z@x.in" }));
  await assertFails(db.doc("users/m1").update({ role: "owner" }));
});

test("members and deactivated admins cannot change roles", async () => {
  await assertFails(as("m1", "m1@x.in").doc("users/m1").update({ role: "admin" }));
  await assertFails(as("m1", "m1@x.in").doc("users/m2").update({ role: "lead" }));
  await assertFails(as("oldboss", "old@x.in").doc("users/m2").update({ role: "lead" }));
});

test("nobody deletes a profile", async () => {
  await assertFails(as("boss", "boss@x.in").doc("users/m1").delete());
});

test("audit log: admin reads and appends for self; nobody edits or deletes", async () => {
  const entry = {
    action: "user.access_changed",
    actorUid: "boss",
    targetUid: "m1",
    role: "lead",
    active: true,
    at: serverTimestamp(),
  };
  const boss = as("boss", "boss@x.in");
  await assertSucceeds(boss.doc("auditLogs/a1").get());
  await assertSucceeds(boss.collection("auditLogs").add(entry));
  await assertFails(boss.collection("auditLogs").add({ ...entry, actorUid: "someone-else" }));
  await assertFails(boss.doc("auditLogs/a1").update({ action: "y" }));
  await assertFails(boss.doc("auditLogs/a1").delete());
  await assertFails(as("m1", "m1@x.in").doc("auditLogs/a1").get());
});

test("unlisted collections are closed to everyone", async () => {
  const boss = as("boss", "boss@x.in");
  await assertFails(boss.doc("components/c1").get());
  await assertFails(boss.doc("components/c2").set({ name: "y" }));
});


// ---- Billing ----

const party = (name = "Asha Rao") => ({ name, address: "", contact: "" });
const draft = (uid, extra = {}) => ({
  service: "printing3d",
  billTo: party(),
  deliveredTo: party(),
  lines: [{ description: "Filament", quantity: 10, unit: "gram", ratePaise: 200 }],
  instructions: "",
  status: "draft",
  isPaid: false,
  localArchived: false,
  createdBy: uid,
  createdAt: serverTimestamp(),
  ...extra,
});

const seedBill = (id, data) =>
  env.withSecurityRulesDisabled((ctx) => ctx.firestore().doc(`bills/${id}`).set(data));

const istDayKey = () => {
  const t = new Date(Date.now() + 330 * 60000);
  const p = (n) => String(n).padStart(2, "0");
  return `${t.getUTCFullYear()}${p(t.getUTCMonth() + 1)}${p(t.getUTCDate())}`;
};

const issueBatch = (db, id, seq, number) => {
  const batch = db.batch();
  batch.set(db.doc(`counters/bill-${istDayKey()}`), { n: seq });
  batch.update(db.doc(`bills/${id}`), {
    status: "issued",
    number,
    issuedAt: serverTimestamp(),
    issuedBy: "boss",
    driveStatus: "pending",
  });
  return batch.commit();
};

test("bills: members read nothing, leads and admins read", async () => {
  await seedBill("b1", draft("lead1", { createdAt: new Date() }));
  await assertFails(as("m1", "m1@x.in").doc("bills/b1").get());
  await assertSucceeds(as("lead1", "lead1@x.in").doc("bills/b1").get());
  await assertSucceeds(as("boss", "boss@x.in").doc("bills/b1").get());
});

test("bills: a lead drafts, a member cannot, status must be draft", async () => {
  await assertSucceeds(as("lead1", "lead1@x.in").doc("bills/n1").set(draft("lead1")));
  await assertFails(as("m1", "m1@x.in").doc("bills/n2").set(draft("m1")));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/n3").set(draft("lead1", { status: "issued" })));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/n4").set(draft("boss")));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/n5").set(draft("lead1", { isPaid: true })));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/n6").set(draft("lead1", { number: "1" })));
});

test("bills: a draft can be edited by its creator or an admin, not by another lead", async () => {
  await seedBill("b1", draft("lead1", { createdAt: new Date() }));
  const change = { instructions: "Handle with care" };
  await assertSucceeds(as("lead1", "lead1@x.in").doc("bills/b1").update(change));
  await assertSucceeds(as("boss", "boss@x.in").doc("bills/b1").update(change));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/b1").update({ status: "issued" }));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/b1").update({ number: "20260101001" }));
});

test("bills: drafts delete by creator or admin; issued bills never", async () => {
  await seedBill("b1", draft("lead1", { createdAt: new Date() }));
  await seedBill("b2", draft("lead1", { createdAt: new Date(), status: "issued", number: "20260101001" }));
  await assertSucceeds(as("lead1", "lead1@x.in").doc("bills/b1").delete());
  await assertFails(as("boss", "boss@x.in").doc("bills/b2").delete());
});

test("bills: an admin issues with the next number; a lead cannot", async () => {
  await seedBill("b1", draft("lead1", { createdAt: new Date() }));
  const key = istDayKey();
  await assertFails(issueBatch(as("lead1", "lead1@x.in"), "b1", 1, `${key}001`));
  await assertFails(issueBatch(as("boss", "boss@x.in"), "b1", 1, `${key}002`));
  await assertSucceeds(issueBatch(as("boss", "boss@x.in"), "b1", 1, `${key}001`));
});

test("bills: the counter only steps by one", async () => {
  const db = as("boss", "boss@x.in");
  const key = istDayKey();
  await env.withSecurityRulesDisabled((ctx) =>
    ctx.firestore().doc(`counters/bill-${key}`).set({ n: 4 }));
  await assertFails(db.doc(`counters/bill-${key}`).set({ n: 9 }));
  await assertFails(db.doc(`counters/bill-${key}`).set({ n: 4 }));
  await assertSucceeds(db.doc(`counters/bill-${key}`).set({ n: 5 }));
  await assertFails(as("lead1", "lead1@x.in").doc(`counters/bill-${key}`).get());
});

test("bills: an issued bill is locked; only admin marks paid or archived", async () => {
  await seedBill("b1", draft("lead1", {
    createdAt: new Date(), status: "issued", number: "20260101001", driveStatus: "pending",
  }));
  const boss = as("boss", "boss@x.in");
  await assertFails(boss.doc("bills/b1").update({ instructions: "x" }));
  await assertFails(boss.doc("bills/b1").update({ lines: [] }));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/b1").update({
    isPaid: true, paidAt: serverTimestamp(), paidBy: "lead1" }));
  await assertSucceeds(boss.doc("bills/b1").update({
    isPaid: true, paidAt: serverTimestamp(), paidBy: "boss" }));
  await assertSucceeds(boss.doc("bills/b1").update({ isPaid: false, paidAt: null, paidBy: null }));
  await assertSucceeds(boss.doc("bills/b1").update({ localArchived: true, driveStatus: "uploaded", driveFileId: "f1" }));
  await assertSucceeds(boss.doc("bills/b1").update({ driveStatus: "failed" }));
  await assertFails(boss.doc("bills/b1").update({ driveStatus: "done" }));
  await assertFails(boss.doc("bills/b1").update({ driveFileId: 42 }));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/b1").update({ driveStatus: "uploaded", driveFileId: "f1" }));
  await assertFails(as("lead1", "lead1@x.in").doc("bills/b1").update({ localArchived: true }));
});

test("drive connection: admin only, shape checked", async () => {
  const conn = { email: "trust@x.in", refreshToken: "r" };
  const boss = as("boss", "boss@x.in");
  await assertSucceeds(boss.doc("settings/drive").set(conn));
  await assertSucceeds(boss.doc("settings/drive").get());
  await assertFails(boss.doc("settings/drive").set({ ...conn, extra: 1 }));
  await assertFails(boss.doc("settings/drive").set({ ...conn, refreshToken: 5 }));
  const lead = as("lead1", "lead1@x.in");
  await assertFails(lead.doc("settings/drive").get());
  await assertFails(lead.doc("settings/drive").set(conn));
});

test("billing settings: admin only, shape checked", async () => {
  const settings = {
    signatoryName: "A", signatoryDesignation: "Trustee",
    bankDetails: "Acct", upiId: "a@upi", signature: null, seal: null, upiQr: null,
  };
  await assertSucceeds(as("boss", "boss@x.in").doc("settings/billing").set(settings));
  await assertSucceeds(as("boss", "boss@x.in").doc("settings/billing").get());
  await assertFails(as("boss", "boss@x.in").doc("settings/billing").set({ ...settings, extra: 1 }));
  await assertFails(as("lead1", "lead1@x.in").doc("settings/billing").get());
  await assertFails(as("lead1", "lead1@x.in").doc("settings/billing").set(settings));
});

test("bills: a draft may mix services and the lines carry their job", async () => {
  const job = { items: 2, hours: 3.5, grams: 42, discountPaise: 0 };
  const lines = [
    { description: "Print", quantity: 2, unit: "item", ratePaise: 25900, fixed: false, kind: "printing3d", job },
    { description: "Guidance", quantity: 1, unit: "", ratePaise: 150000, fixed: true, kind: "projectGuidance", job: null },
  ];
  const lead = as("lead1", "lead1@x.in");
  await assertSucceeds(lead.doc("bills/j1").set(draft("lead1", { service: "mixed", lines })));
  await assertSucceeds(lead.doc("bills/j1").update({ lines: [lines[0]] }));
  await assertFails(lead.doc("bills/j2").set(draft("lead1", { service: "nonsense" })));
});
