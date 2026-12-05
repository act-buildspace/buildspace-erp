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

