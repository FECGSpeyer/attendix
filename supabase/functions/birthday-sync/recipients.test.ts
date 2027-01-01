// Multi-tenant checks of the birthday recipients (recipients.ts).
// Run: node --experimental-strip-types --test supabase/functions/birthday-sync/*.test.ts
//  or: deno test supabase/functions/birthday-sync/
// CI runs them in .github/workflows/ci.yml (job "Analyze").
import { test } from "node:test";
import assert from "node:assert/strict";
import {
  archivedAccounts,
  birthdayRecipients,
  birthdaysOfTenant,
  type BirthdayPerson,
  type BirthdayPlayerLink,
  type BirthdayTenantUser,
  isUuid,
  normalizeId,
  uuidsOnly,
  tenantEnabled,
  WISH_ROLES,
  BIRTHDAY_LIST_ROLES,
} from "./recipients.ts";

const ADMIN = 1;
const PLAYER = 2;
const VIEWER = 3;
const HELPER = 4;
const RESPONSIBLE = 5;
const PARENT = 6;
const APPLICANT = 7;
const VOICE_LEADER = 8;
const VOICE_LEADER_HELPER = 9;

const TENANT_A = 10; // the owner is Admin here
const TENANT_B = 20; // the owner is only a member here

const config = (id: string | null, enabled_tenants: (number | string)[] | null = null) => ({
  id,
  telegram_chat_id: null as string | null,
  push_enabled: true as boolean | null,
  enabled_tenants,
});
type Config = ReturnType<typeof config>;

const run = (
  tenantId: number,
  tenantUsers: BirthdayTenantUser[],
  birthdays: BirthdayPerson[],
  configs: Config[],
  players: BirthdayPlayerLink[] = [],
) => birthdayRecipients({ tenantId, tenantUsers, birthdays, players, configs });

type Result = ReturnType<typeof run>;
const ids = (list: Result) => list.map((r) => r.config.id).sort();
/// "id:kind" per recipient, sorted.
const kinds = (list: Result) => list.map((r) => `${r.config.id}:${r.kind}`).sort();

// The owner is in two tenants: Admin in A, player in B.
const tenantUsers = [
  { userId: "owner", tenantId: TENANT_A, role: ADMIN },
  { userId: "owner", tenantId: TENANT_B, role: PLAYER },
  { userId: "lead-b", tenantId: TENANT_B, role: RESPONSIBLE },
  { userId: "birthday-b", tenantId: TENANT_B, role: PLAYER },
];
const configs = [config("owner"), config("lead-b"), config("birthday-b")];
const birthdaysA = [{ tenantId: TENANT_A, appId: null }];
const birthdaysB = [{ tenantId: TENANT_B, appId: "birthday-b" }];

test("a user gets the birthdays of a tenant only where they are a member", () => {
  assert.deepEqual(kinds(run(TENANT_A, tenantUsers, birthdaysA, configs)), ["owner:list"]);
  // B: the owner is a player there and gets B's list too (as in the old app).
  assert.deepEqual(kinds(run(TENANT_B, tenantUsers, birthdaysB, configs)), ["birthday-b:self", "lead-b:list", "owner:list"]);
});

test("every member with the switch on gets the list, not Beobachter or applicants; the birthday person the own wish", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: RESPONSIBLE },
    { userId: "player", tenantId: TENANT_B, role: PLAYER },
    { userId: "helper", tenantId: TENANT_B, role: HELPER },
    { userId: "parent", tenantId: TENANT_B, role: PARENT },
    { userId: "applicant", tenantId: TENANT_B, role: APPLICANT },
    { userId: "viewer", tenantId: TENANT_B, role: VIEWER },
    { userId: "voice-leader", tenantId: TENANT_B, role: VOICE_LEADER },
    { userId: "voice-leader-helper", tenantId: TENANT_B, role: VOICE_LEADER_HELPER },
    { userId: "birthday-b", tenantId: TENANT_B, role: PLAYER },
  ];
  const all = users.map((u) => config(u.userId));
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, all)), [
    "birthday-b:self", "helper:list", "lead:list", "parent:list", "player:list",
    "voice-leader-helper:list", "voice-leader:list",
  ]);
});

test("a member with the birthdays switch off gets no list", () => {
  const users = [{ userId: "player", tenantId: TENANT_B, role: PLAYER }];
  const off = { ...config("player"), birthdays: false };
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [off]), []);
});

test("the own birthday wish needs membership in exactly that tenant", () => {
  // The birthday person of B is a member of A only – no wish via B.
  const users = [{ userId: "birthday-b", tenantId: TENANT_A, role: PLAYER }];
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("birthday-b")]), []);
});

test("an Admin role in another tenant does not count", () => {
  const users = [
    { userId: "owner", tenantId: TENANT_A, role: ADMIN },
    { userId: "owner", tenantId: TENANT_B, role: VIEWER },
  ];
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("owner")]), []);
});

test("enabled_tenants and the channels still apply", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
    { userId: "muted", tenantId: TENANT_B, role: ADMIN },
    { userId: "nochannel", tenantId: TENANT_B, role: ADMIN },
  ];
  const list = [
    config("lead", null),
    config("muted", [TENANT_A]),
    { ...config("nochannel"), push_enabled: false },
  ];
  assert.deepEqual(ids(run(TENANT_B, users, birthdaysB, list)), ["lead"]);
  assert.deepEqual(ids(run(TENANT_B, users, birthdaysB, [config("lead", [TENANT_B])])), ["lead"]);
});

test("enabled_tenants = [] means every tenant switched off (as in the app), null means all", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
    { userId: "birthday-b", tenantId: TENANT_B, role: PLAYER },
  ];
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("lead", []), config("birthday-b", [])]), []);
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, [config("lead", null), config("birthday-b", null)])),
    ["birthday-b:self", "lead:list"]);
  // A config row without the field at all counts as null (all tenants).
  const { enabled_tenants: _, ...missing } = config("lead");
  assert.deepEqual(ids(run(TENANT_B, users, birthdaysB, [missing as Config])), ["lead"]);
});

test("tenantEnabled: null = all, list = exactly these (ids as strings too), [] or no list = none", () => {
  assert.equal(tenantEnabled(null, TENANT_B), true);
  assert.equal(tenantEnabled(undefined, TENANT_B), true);
  assert.equal(tenantEnabled([], TENANT_B), false);
  assert.equal(tenantEnabled([TENANT_A], TENANT_B), false);
  assert.equal(tenantEnabled([TENANT_A, String(TENANT_B)], TENANT_B), true);
  assert.equal(tenantEnabled(String(TENANT_B), TENANT_B), false); // not a list: fails closed
  assert.equal(tenantEnabled({ 0: TENANT_B }, TENANT_B), false);
});

test("an empty telegram_chat_id (disconnected) is no channel", () => {
  const users = [
    { userId: "telegram", tenantId: TENANT_B, role: ADMIN },
    { userId: "disconnected", tenantId: TENANT_B, role: ADMIN },
  ];
  const list = [
    { ...config("telegram"), push_enabled: false, telegram_chat_id: "4711" },
    { ...config("disconnected"), push_enabled: false, telegram_chat_id: "" },
    { ...config("disconnected-null"), push_enabled: null, telegram_chat_id: "" },
  ];
  assert.deepEqual(ids(run(TENANT_B, users, birthdaysB, list)), ["telegram"]);
});

test("user ids with stray whitespace still match", () => {
  const users = [{ userId: " lead\n", tenantId: TENANT_B, role: ADMIN }];
  assert.deepEqual(ids(run(TENANT_B, users, birthdaysB, [config("lead")])), ["lead"]);
});

test("a birthday person never gets the list, whatever the id spelling", () => {
  const users = [
    { userId: "birthday-b \n", tenantId: TENANT_B, role: PLAYER },
    { userId: "other", tenantId: TENANT_B, role: PLAYER },
  ];
  const birthdays = [{ tenantId: TENANT_B, appId: " birthday-b" }, { tenantId: TENANT_B, appId: "Other" }];
  const result = run(TENANT_B, users, birthdays, [config("birthday-b"), config("other")]);
  // UUIDs are compared lowercased: "Other" is the birthday of "other". Both
  // only get their own wish, never the list.
  assert.deepEqual(kinds(result), ["birthday-b:self", "other:self"]);
  const self = result.find((r) => r.config.id === "birthday-b")!;
  assert.equal(self.kind === "self" && self.entry?.appId, " birthday-b");
});

test("an Admin/Verantwortliche with an own birthday gets the own wish (as before)", () => {
  const users = [{ userId: "lead", tenantId: TENANT_B, role: ADMIN }];
  const birthdays = [{ tenantId: TENANT_B, appId: "lead" }, { tenantId: TENANT_B, appId: null }];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdays, [config("lead")])), ["lead:self"]);
});

test("roles stored as strings are read as numbers", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: "5" as unknown as number },
    { userId: "player", tenantId: TENANT_B, role: "2" as unknown as number },
  ];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, [config("lead"), config("player")])), ["lead:list", "player:list"]);
});

test("own wish for members, not for Beobachter, Eltern, applicants or entries without appId", () => {
  const users = [
    { userId: "viewer", tenantId: TENANT_B, role: VIEWER },
    { userId: "parent", tenantId: TENANT_B, role: PARENT },
    { userId: "applicant", tenantId: TENANT_B, role: APPLICANT },
    { userId: "helper", tenantId: TENANT_B, role: HELPER },
  ];
  const birthdays = [
    { tenantId: TENANT_B, appId: "viewer" },
    { tenantId: TENANT_B, appId: "parent" },
    { tenantId: TENANT_B, appId: "applicant" },
    { tenantId: TENANT_B, appId: "helper" },
    { tenantId: TENANT_B, appId: null },
    { tenantId: TENANT_B, appId: "  " },
  ];
  assert.deepEqual(
    kinds(run(TENANT_B, users, birthdays, users.map((u) => config(u.userId)))),
    ["helper:self"],
  );
  // Birthday persons never get the list, also where they get no wish.
});

test("tenant ids returned as strings still separate the tenants", () => {
  const asString = (n: number) => String(n) as unknown as number;
  const users = [
    { userId: "owner", tenantId: asString(TENANT_A), role: ADMIN },
    { userId: "owner", tenantId: asString(TENANT_B), role: PLAYER },
  ];
  const list = [config("owner", [asString(TENANT_A), TENANT_B])];
  assert.deepEqual(kinds(run(TENANT_A, users, birthdaysA, list)), ["owner:list"]);
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, list)), ["owner:list"]);
  // A tenant not in enabled_tenants still gets nothing.
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("owner", [asString(TENANT_A)])]), []);
});

// --- archived / handed over members (player.left) ---------------------------

test("an archived (handed over) former lead gets no list any more", () => {
  const users = [
    { userId: "ex-lead", tenantId: TENANT_B, role: RESPONSIBLE },
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
  ];
  const players = [
    { tenantId: TENANT_B, appId: "ex-lead", left: "2026-11-01T00:00:00Z" },
    { tenantId: TENANT_B, appId: "lead", left: null, pending: false },
  ];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, [config("ex-lead"), config("lead")], players)), ["lead:list"]);
});

test("an Admin without a player row and a reactivated account keep the list", () => {
  const users = [
    { userId: "admin-no-player", tenantId: TENANT_B, role: ADMIN },
    { userId: "reactivated", tenantId: TENANT_B, role: RESPONSIBLE },
  ];
  // Several player rows per appId: an old archived one next to the new active one.
  const players = [
    { tenantId: TENANT_B, appId: "reactivated", left: "2025-01-01T00:00:00Z" },
    { tenantId: TENANT_B, appId: "reactivated", left: null, pending: false },
  ];
  assert.deepEqual(
    kinds(run(TENANT_B, users, birthdaysB, [config("admin-no-player"), config("reactivated")], players)),
    ["admin-no-player:list", "reactivated:list"],
  );
});

test("archived in one tenant does not affect another tenant", () => {
  const users = [
    { userId: "owner", tenantId: TENANT_A, role: ADMIN },
    { userId: "owner", tenantId: TENANT_B, role: ADMIN },
  ];
  const players = [
    { tenantId: TENANT_A, appId: "owner", left: null, pending: false },
    { tenantId: TENANT_B, appId: "owner", left: "2026-10-01T00:00:00Z" },
  ];
  assert.deepEqual(kinds(run(TENANT_A, users, birthdaysA, [config("owner")], players)), ["owner:list"]);
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("owner")], players), []);
});

test("archivedAccounts: only accounts with archived and no active rows", () => {
  const players = [
    { tenantId: TENANT_B, appId: "a", left: "x" },
    { tenantId: TENANT_B, appId: "a", left: "y" },
    { tenantId: TENANT_B, appId: "b", left: "x" },
    { tenantId: TENANT_B, appId: " b ", left: null, pending: false },
    { tenantId: TENANT_A, appId: "c", left: "x" },
    { tenantId: TENANT_B, appId: null, left: "x" },
  ];
  assert.deepEqual([...archivedAccounts(players, TENANT_B)], ["a"]);
});

test("an unconfirmed application does not bring back an archived former lead", () => {
  const users = [
    { userId: "ex-lead", tenantId: TENANT_B, role: ADMIN },
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
  ];
  for (const pending of [true, null, undefined]) {
    const players = [
      { tenantId: TENANT_B, appId: "ex-lead", left: "2026-11-01T00:00:00Z" },
      // A new application (pending true, or unknown) next to the archived row.
      { tenantId: TENANT_B, appId: "ex-lead", left: null, pending },
    ];
    assert.deepEqual(
      kinds(run(TENANT_B, users, birthdaysB, [config("ex-lead"), config("lead")], players)),
      ["lead:list"],
      String(pending),
    );
  }
  // Confirmed (pending false): reactivated, gets the list again.
  const confirmed = [
    { tenantId: TENANT_B, appId: "ex-lead", left: "2026-11-01T00:00:00Z" },
    { tenantId: TENANT_B, appId: "ex-lead", left: null, pending: false },
  ];
  assert.deepEqual(
    kinds(run(TENANT_B, users, birthdaysB, [config("ex-lead"), config("lead")], confirmed)),
    ["ex-lead:list", "lead:list"],
  );
});

test("only a pending player row (no archived one) does not archive an account", () => {
  const users = [{ userId: "lead", tenantId: TENANT_B, role: ADMIN }];
  const players = [{ tenantId: TENANT_B, appId: "lead", left: null, pending: true }];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, [config("lead")], players)), ["lead:list"]);
});

// --- UUIDs before .in(...) filters ------------------------------------------

test("isUuid: only normalized 8-4-4-4-12 hex ids", () => {
  assert.equal(isUuid("8f14e45f-ceea-467a-9575-8d1b2c3a4e5f"), true);
  assert.equal(isUuid("8F14E45F-CEEA-467A-9575-8D1B2C3A4E5F"), false); // normalize first
  assert.equal(isUuid("8f14e45f-ceea-467a-9575-8d1b2c3a4e5"), false);
  assert.equal(isUuid("8f14e45fceea467a95758d1b2c3a4e5f"), false);
  assert.equal(isUuid("zf14e45f-ceea-467a-9575-8d1b2c3a4e5f"), false);
  assert.equal(isUuid("lead"), false);
  assert.equal(isUuid(""), false);
});

test("uuidsOnly: broken ids are dropped and counted, the valid ones stay", () => {
  const good = "8f14e45f-ceea-467a-9575-8d1b2c3a4e5f";
  const other = "11111111-2222-4333-8444-555555555555";
  const result = uuidsOnly([
    ` ${good.toUpperCase()}\n`, good, other, "not-a-uuid", "8f14e45f-ceea", null, undefined, 42, "", "  ",
  ]);
  assert.deepEqual(result.ids, [good, other]);
  assert.equal(result.dropped, 2);
  assert.deepEqual(uuidsOnly([]), { ids: [], dropped: 0 });
});

// --- unconfirmed applicants, several entries per account -------------------

test("unconfirmed applicants (pending) are in no list and get no wish", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
    { userId: "pending-person", tenantId: TENANT_B, role: PLAYER },
  ];
  const birthdays = [{ tenantId: TENANT_B, appId: "pending-person", pending: true }];
  // Only a pending birthday: nobody is notified at all.
  assert.deepEqual(run(TENANT_B, users, birthdays, [config("lead"), config("pending-person")]), []);
  assert.deepEqual(birthdaysOfTenant([...birthdays, ...birthdaysB], TENANT_B), birthdaysB);
});

test("several birthday entries for one account: one wish without an age", () => {
  const users = [{ userId: "shared", tenantId: TENANT_B, role: PLAYER }];
  const birthdays = [
    { tenantId: TENANT_B, appId: "shared" },
    { tenantId: TENANT_B, appId: "shared" },
  ];
  const result = run(TENANT_B, users, birthdays, [config("shared"), config("shared")]);
  assert.equal(result.length, 1);
  assert.equal(result[0].kind, "self");
  assert.equal(result[0].kind === "self" && result[0].entry, null);
});

test("no list without birthdays of this tenant", () => {
  const users = [{ userId: "lead", tenantId: TENANT_B, role: ADMIN }];
  assert.deepEqual(run(TENANT_B, users, birthdaysA, [config("lead")]), []);
});

test("an archived row with a badly stored appId still hides the former lead", () => {
  const users = [{ userId: "ex-lead", tenantId: TENANT_B, role: ADMIN }];
  const players = [{ tenantId: TENANT_B, appId: " ex-lead\n", left: "2026-11-01T00:00:00Z" }];
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("ex-lead")], players), []);
});

test("UUIDs match whatever their case (tenantUsers, birthday, player and config)", () => {
  const upper = "8F14E45F-CEEA-467A-9575-8D1B2C3A4E5F";
  const lower = upper.toLowerCase();
  const users = [
    { userId: upper, tenantId: TENANT_B, role: ADMIN },
    { userId: lower.replace("8f14", "1111"), tenantId: TENANT_B, role: PLAYER },
  ];
  const birthdays = [{ tenantId: TENANT_B, appId: upper.replace("8F14", "1111") }];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdays, [config(lower), config(upper.replace("8F14", "1111"))])),
    [`${upper.replace("8F14", "1111")}:self`, `${lower}:list`]);
  // An archived row written in other case still hides the former lead.
  const players = [{ tenantId: TENANT_B, appId: ` ${lower}`, left: "2026-01-01" }];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdays, [config(upper)], players)), []);
});

test("normalizeId: whitespace out, lowercase, no string = ''", () => {
  assert.equal(normalizeId(" AbC-1\n"), "abc-1");
  assert.equal(normalizeId(null), "");
  assert.equal(normalizeId(undefined), "");
  assert.equal(normalizeId(42), "");
  assert.equal(normalizeId("  "), "");
});

test("rows without a user id are skipped, the others still get theirs", () => {
  const users: BirthdayTenantUser[] = [
    { userId: null, tenantId: TENANT_B, role: ADMIN },
    { userId: "", tenantId: TENANT_B, role: ADMIN },
    { userId: " \n", tenantId: TENANT_B, role: ADMIN },
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
    { userId: "birthday-b", tenantId: TENANT_B, role: PLAYER },
  ];
  const players = [{ tenantId: TENANT_B, appId: null, left: "2026-01-01" }];
  const birthdays = [...birthdaysB, { tenantId: TENANT_B, appId: "  " }];
  const list = [config(null), config(""), config("lead"), config("birthday-b")];
  assert.deepEqual(kinds(run(TENANT_B, users, birthdays, list, players)), ["birthday-b:self", "lead:list"]);
});

test("own wish only for the allowlisted roles 1, 2, 4, 5, 8, 9", () => {
  assert.deepEqual(WISH_ROLES, [ADMIN, PLAYER, HELPER, RESPONSIBLE, VOICE_LEADER, VOICE_LEADER_HELPER]);
  for (const role of [0, VIEWER, PARENT, APPLICANT, 10, 99, -1, NaN]) {
    const users = [{ userId: "birthday-b", tenantId: TENANT_B, role }];
    assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("birthday-b")]), [], `role ${role}`);
  }
  // List only for the allowlisted roles 1, 2, 4, 5, 6, 8, 9.
  assert.deepEqual(BIRTHDAY_LIST_ROLES, [ADMIN, PLAYER, HELPER, RESPONSIBLE, PARENT, VOICE_LEADER, VOICE_LEADER_HELPER]);
  for (const role of [0, VIEWER, APPLICANT, 10, 99, -1, NaN]) {
    const users = [{ userId: "other", tenantId: TENANT_B, role }];
    assert.deepEqual(run(TENANT_B, users, birthdaysB, [config("other")]), [], `list role ${role}`);
  }
  for (const role of [ADMIN, PLAYER, HELPER, RESPONSIBLE, VOICE_LEADER, VOICE_LEADER_HELPER, "2" as unknown as number]) {
    const users = [{ userId: "birthday-b", tenantId: TENANT_B, role }];
    assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, [config("birthday-b")])), ["birthday-b:self"], `role ${role}`);
  }
});

test("per group: the own birthdays switch of a group wins over the general one", () => {
  const users = [{ userId: "lead-b", tenantId: TENANT_B, role: RESPONSIBLE }];
  const off = { ...config("lead-b"), birthdays: true, tenant_settings: { [String(TENANT_B)]: { birthdays: false } } };
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [off]), []);
  const onlyHere = { ...config("lead-b"), birthdays: false, tenant_settings: { [String(TENANT_B)]: { birthdays: true } } };
  assert.deepEqual(kinds(run(TENANT_B, users, birthdaysB, [onlyHere])), ["lead-b:list"]);
  const general = { ...config("lead-b"), birthdays: false, tenant_settings: { "99": { birthdays: true } } };
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [general]), [], "other group's value does not count");
  const nullGeneral = { ...config("lead-b"), birthdays: null };
  assert.deepEqual(run(TENANT_B, users, birthdaysB, [nullGeneral]), [], "null = off, as the old filter");
});
