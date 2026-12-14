// Multi-tenant checks of the birthday recipients (recipients.ts).
// Run: node --experimental-strip-types --test supabase/functions/birthday-sync/recipients.test.ts
//  or: deno test supabase/functions/birthday-sync/recipients.test.ts
import { test } from "node:test";
import assert from "node:assert/strict";
import { birthdayRecipients } from "./recipients.ts";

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

const config = (id: string, enabled_tenants: number[] | null = null) => ({
  id,
  telegram_chat_id: null,
  push_enabled: true,
  enabled_tenants,
});

type Result = ReturnType<typeof birthdayRecipients>;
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

test("a user gets the birthdays of a tenant only where they are Admin or Verantwortliche", () => {
  assert.deepEqual(kinds(birthdayRecipients(TENANT_A, tenantUsers, birthdaysA, configs)), ["owner:list"]);
  // B: the owner is only a player there – nothing about B's people.
  assert.deepEqual(
    kinds(birthdayRecipients(TENANT_B, tenantUsers, birthdaysB, configs)),
    ["birthday-b:self", "lead-b:list"],
  );
});

test("members without a leading role get nothing, only the birthday person their own wish", () => {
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
  assert.deepEqual(
    kinds(birthdayRecipients(TENANT_B, users, birthdaysB, all)),
    ["birthday-b:self", "lead:list"],
  );
});

test("the own birthday wish needs membership in exactly that tenant", () => {
  // The birthday person of B is a member of A only – no wish via B.
  const users = [{ userId: "birthday-b", tenantId: TENANT_A, role: PLAYER }];
  assert.deepEqual(birthdayRecipients(TENANT_B, users, birthdaysB, [config("birthday-b")]), []);
});

test("an Admin role in another tenant does not count", () => {
  const users = [
    { userId: "owner", tenantId: TENANT_A, role: ADMIN },
    { userId: "owner", tenantId: TENANT_B, role: VIEWER },
  ];
  assert.deepEqual(birthdayRecipients(TENANT_B, users, birthdaysB, [config("owner")]), []);
});

test("enabled_tenants and the channels still apply", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: ADMIN },
    { userId: "muted", tenantId: TENANT_B, role: ADMIN },
    { userId: "nochannel", tenantId: TENANT_B, role: ADMIN },
  ];
  const list = [
    config("lead", []),
    config("muted", [TENANT_A]),
    { ...config("nochannel"), push_enabled: false },
  ];
  assert.deepEqual(ids(birthdayRecipients(TENANT_B, users, birthdaysB, list)), ["lead"]);
  assert.deepEqual(
    ids(birthdayRecipients(TENANT_B, users, birthdaysB, [config("lead", [TENANT_B])])),
    ["lead"],
  );
});

test("user ids with stray whitespace still match", () => {
  const users = [{ userId: " lead\n", tenantId: TENANT_B, role: ADMIN }];
  assert.deepEqual(ids(birthdayRecipients(TENANT_B, users, birthdaysB, [config("lead")])), ["lead"]);
});

test("a birthday person never gets the list, whatever the id spelling", () => {
  const users = [
    { userId: "birthday-b \n", tenantId: TENANT_B, role: PLAYER },
    { userId: "other", tenantId: TENANT_B, role: PLAYER },
  ];
  const birthdays = [{ tenantId: TENANT_B, appId: " birthday-b" }, { tenantId: TENANT_B, appId: "Other" }];
  const result = birthdayRecipients(TENANT_B, users, birthdays, [config("birthday-b"), config("other")]);
  // "other" matches no birthday (case differs) and is no lead: nothing.
  assert.deepEqual(kinds(result), ["birthday-b:self"]);
  const self = result[0];
  assert.equal(self.kind === "self" && self.entry.appId, " birthday-b");
});

test("an Admin/Verantwortliche with an own birthday gets the own wish (as before)", () => {
  const users = [{ userId: "lead", tenantId: TENANT_B, role: ADMIN }];
  const birthdays = [{ tenantId: TENANT_B, appId: "lead" }, { tenantId: TENANT_B, appId: null }];
  assert.deepEqual(kinds(birthdayRecipients(TENANT_B, users, birthdays, [config("lead")])), ["lead:self"]);
});

test("roles stored as strings are read as numbers", () => {
  const users = [
    { userId: "lead", tenantId: TENANT_B, role: "5" as unknown as number },
    { userId: "player", tenantId: TENANT_B, role: "2" as unknown as number },
  ];
  assert.deepEqual(
    kinds(birthdayRecipients(TENANT_B, users, birthdaysB, [config("lead"), config("player")])),
    ["lead:list"],
  );
});

test("own wish for every member role except Beobachter, no recipient without appId", () => {
  const users = [
    { userId: "viewer", tenantId: TENANT_B, role: VIEWER },
    { userId: "parent", tenantId: TENANT_B, role: PARENT },
    { userId: "applicant", tenantId: TENANT_B, role: APPLICANT },
  ];
  const birthdays = [
    { tenantId: TENANT_B, appId: "viewer" },
    { tenantId: TENANT_B, appId: "parent" },
    { tenantId: TENANT_B, appId: "applicant" },
    { tenantId: TENANT_B, appId: null },
    { tenantId: TENANT_B, appId: "  " },
  ];
  assert.deepEqual(
    kinds(birthdayRecipients(TENANT_B, users, birthdays, users.map((u) => config(u.userId)))),
    ["applicant:self", "parent:self"],
  );
});

test("tenant ids returned as strings still separate the tenants", () => {
  const asString = (n: number) => String(n) as unknown as number;
  const users = [
    { userId: "owner", tenantId: asString(TENANT_A), role: ADMIN },
    { userId: "owner", tenantId: asString(TENANT_B), role: PLAYER },
  ];
  const list = [config("owner", [asString(TENANT_A), TENANT_B])];
  assert.deepEqual(kinds(birthdayRecipients(TENANT_A, users, birthdaysA, list)), ["owner:list"]);
  assert.deepEqual(birthdayRecipients(TENANT_B, users, birthdaysB, list), []);
});
