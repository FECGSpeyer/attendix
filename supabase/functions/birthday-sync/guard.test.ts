// Caller check and "already sent today" of birthday-sync (guard.ts).
// Run: node --experimental-strip-types --test supabase/functions/birthday-sync/*.test.ts
import { test } from "node:test";
import assert from "node:assert/strict";
import { berlinDay, checkCaller, claimedOnly, CRON_SECRET_HEADER, safeEqual, type SentClaim } from "./guard.ts";

const CRON = "cron-secret-0123456789abcdef";
const SERVICE = "service-role-key-0123456789abcdef";
const ANON = "anon-key-0123456789abcdef";
const secrets = { cronSecret: CRON, serviceRoleKey: SERVICE };

const headers = (h: Record<string, string>) => (name: string) => {
  const key = Object.keys(h).find((k) => k.toLowerCase() === name.toLowerCase());
  return key ? h[key] : null;
};

test("the cron job with its secret header may call", () => {
  const result = checkCaller("POST", headers({ Authorization: `Bearer ${ANON}`, [CRON_SECRET_HEADER]: CRON }), secrets);
  assert.deepEqual(result, { ok: true, via: "cron-secret" });
});

test("the service role key may call", () => {
  assert.deepEqual(
    checkCaller("post", headers({ authorization: `Bearer ${SERVICE}` }), secrets),
    { ok: true, via: "service-role" },
  );
});

test("the anon key, a user JWT, a wrong secret or nothing are refused", () => {
  const refused: Record<string, string>[] = [
    { Authorization: `Bearer ${ANON}` },
    { Authorization: "Bearer eyJhbGciOiJIUzI1NiJ9.user.jwt" },
    { Authorization: `Bearer ${ANON}`, [CRON_SECRET_HEADER]: CRON + "x" },
    { [CRON_SECRET_HEADER]: "" },
    {},
  ];
  for (const h of refused) {
    assert.deepEqual(checkCaller("POST", headers(h), secrets), { ok: false, status: 401 }, JSON.stringify(h));
  }
});

test("only POST", () => {
  for (const method of ["GET", "PUT", "DELETE", "OPTIONS"]) {
    assert.deepEqual(
      checkCaller(method, headers({ [CRON_SECRET_HEADER]: CRON }), secrets),
      { ok: false, status: 405 },
      method,
    );
  }
});

test("missing or too short secrets never match", () => {
  assert.deepEqual(
    checkCaller("POST", headers({ [CRON_SECRET_HEADER]: "" }), { cronSecret: "", serviceRoleKey: "" }),
    { ok: false, status: 401 },
  );
  assert.deepEqual(
    checkCaller("POST", headers({ [CRON_SECRET_HEADER]: "short" }), { cronSecret: "short", serviceRoleKey: null }),
    { ok: false, status: 401 },
  );
  assert.deepEqual(
    checkCaller("POST", headers({ Authorization: "Bearer " }), { cronSecret: null, serviceRoleKey: undefined }),
    { ok: false, status: 401 },
  );
});

test("safeEqual", () => {
  assert.equal(safeEqual("abc", "abc"), true);
  assert.equal(safeEqual("abc", "abd"), false);
  assert.equal(safeEqual("abc", "abcd"), false);
  assert.equal(safeEqual("", ""), true);
});

test("berlinDay: a birthday stored as midnight German time is that German day", () => {
  assert.equal(berlinDay(new Date("1999-12-31T23:00:00Z")), "2000-01-01");
  assert.equal(berlinDay(new Date("2000-07-14T22:00:00Z")), "2000-07-15");
  assert.equal(berlinDay(new Date("2000-01-05T00:00:00Z")), "2000-01-05");
});

test("berlinDay uses the Berlin calendar day", () => {
  // 23:30 UTC on 31 Dec is already 1 Jan in Berlin (UTC+1).
  assert.equal(berlinDay(new Date("2026-12-31T23:30:00Z")), "2027-01-01");
  // 22:30 UTC in summer is 00:30 next day in Berlin (UTC+2).
  assert.equal(berlinDay(new Date("2026-07-14T22:30:00Z")), "2026-07-15");
  assert.equal(berlinDay(new Date("2026-07-14T21:30:00Z")), "2026-07-14");
});

test("a second run on the same day sends nothing again", () => {
  const recipients = [{ id: "a" }, { id: "b" }, { id: "c" }];
  const claimOf = (r: { id: string }): SentClaim => ({ tenant_id: 20, user_id: r.id, day: "2026-12-14" });
  // First run: every claim is new.
  assert.deepEqual(claimedOnly(recipients, claimOf, recipients.map(claimOf)), recipients);
  // Second run: the insert returns nothing (all rows existed already).
  assert.deepEqual(claimedOnly(recipients, claimOf, []), []);
  // Partly sent before: only the new one.
  assert.deepEqual(claimedOnly(recipients, claimOf, [claimOf({ id: "c" })]), [{ id: "c" }]);
});

test("claims are per tenant and day", () => {
  const claimOf = (r: { id: string }): SentClaim => ({ tenant_id: 20, user_id: r.id, day: "2026-12-14" });
  const other = [
    { tenant_id: 10, user_id: "a", day: "2026-12-14" },
    { tenant_id: 20, user_id: "a", day: "2026-12-13" },
  ];
  assert.deepEqual(claimedOnly([{ id: "a" }], claimOf, other), []);
  // bigint tenant ids as strings still match.
  const asString = [{ tenant_id: "20" as unknown as number, user_id: "a", day: "2026-12-14" }];
  assert.deepEqual(claimedOnly([{ id: "a" }], claimOf, asString), [{ id: "a" }]);
});
