// Caller, tenant and status checks of quick-processor (handler.ts).
// Run: node --experimental-strip-types --test supabase/functions/quick-processor/handler.test.ts
//  or: deno test supabase/functions/quick-processor/handler.test.ts
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  activeLeadIds,
  handleRequest,
  safeEqual,
  statusMatchesType,
  type Deps,
  type FeedEntry,
  type MemberPlayerRow,
  type NotificationConfig,
  type PersonAttendanceRow,
  type PlayerRow,
  type PushPayload,
  type TenantUserRow,
} from './handler.ts';

const SERVICE_KEY = 'service-role-secret';
const TENANT_A = 10;
const TENANT_B = 20;
const ADMIN = 1;
const PLAYER = 2;
const RESPONSIBLE = 5;
const PARENT = 6;

// Users: token = "jwt-<userId>".
const MEMBER_A = 'member-a';
const OTHER_A = 'other-a';
const PARENT_A = 'parent-a';
const LEAD_A = 'lead-a';
const ARCHIVED_LEAD_A = 'archived-lead-a';
const REACTIVATED_LEAD_A = 'reactivated-lead-a';
const LEAD_B = 'lead-b';
const ADMIN_A_ONLY = 'admin-a-only'; // Admin of A, nothing in B

interface World {
  personAttendances: PersonAttendanceRow[];
  players: (PlayerRow & { parent_id?: number | null })[];
  tenants: { id: number; longName: string }[];
  tenantUsers: TenantUserRow[];
  notifications: NotificationConfig[];
}

const pa = (
  id: string,
  status: number,
  notes: string,
  person: { id: number; tenantId: number; appId: string | null; parent_id?: number | null; firstName?: string },
  attendanceTenant = person.tenantId,
): PersonAttendanceRow => ({
  id,
  status,
  notes,
  attendance_id: 500,
  attendance: {
    id: 500,
    tenantId: attendanceTenant,
    date: '2026-12-20',
    type: 'uebung',
    typeInfo: null,
    tenant: { id: attendanceTenant, longName: `Gruppe ${attendanceTenant}` },
  },
  person: {
    id: person.id,
    tenantId: person.tenantId,
    appId: person.appId,
    parent_id: person.parent_id ?? null,
    firstName: person.firstName ?? 'Max',
    lastName: 'Muster',
  },
});

const config = (id: string, extra: Partial<NotificationConfig> = {}): NotificationConfig => ({
  id,
  enabled: true,
  telegram_chat_id: `chat-${id}`,
  signins: true,
  signouts: true,
  enabled_tenants: null,
  push_enabled: true,
  push_and_telegram: false,
  language: 'de',
  ...extra,
});

function world(): World {
  return {
    personAttendances: [
      // own row of MEMBER_A, signed out with a reason
      pa('pa-own', 2, 'Krank', { id: 1, tenantId: TENANT_A, appId: MEMBER_A }),
      // row of another member of A
      pa('pa-other', 2, 'Urlaub', { id: 2, tenantId: TENANT_A, appId: OTHER_A }),
      // child of PARENT_A (parent_id 77), signed out
      pa('pa-child', 2, 'Schule', { id: 3, tenantId: TENANT_A, appId: null, parent_id: 77 }),
      // child of another parent (parent_id 78)
      pa('pa-other-child', 2, 'Schule', { id: 4, tenantId: TENANT_A, appId: null, parent_id: 78 }),
      // row of tenant B
      pa('pa-b', 2, 'Geheim B', { id: 5, tenantId: TENANT_B, appId: 'member-b', firstName: 'Bertha' }),
      // inconsistent: person of B in an attendance of A
      pa('pa-mixed', 2, 'x', { id: 6, tenantId: TENANT_B, appId: MEMBER_A }, TENANT_A),
      // own row, present
      pa('pa-own-present', 1, 'Komme später rein', { id: 1, tenantId: TENANT_A, appId: MEMBER_A }),
    ],
    players: [
      { id: 1, tenantId: TENANT_A, appId: MEMBER_A, firstName: 'Max', lastName: 'Muster', paused: true, paused_until: '2027-01-31', left: null },
      { id: 2, tenantId: TENANT_A, appId: OTHER_A, firstName: 'Olga', lastName: 'Other', paused: true, paused_until: null, left: null },
      { id: 5, tenantId: TENANT_B, appId: 'member-b', firstName: 'Bertha', lastName: 'Fremd', paused: true, paused_until: null, left: null },
      { id: 7, tenantId: TENANT_A, appId: MEMBER_A, firstName: 'Max', lastName: 'Muster', paused: false, paused_until: null, left: null },
      // leads of A with player rows
      { id: 20, tenantId: TENANT_A, appId: LEAD_A, firstName: 'L', lastName: 'A', paused: false, paused_until: null, left: null },
      { id: 21, tenantId: TENANT_A, appId: ARCHIVED_LEAD_A, firstName: 'Ex', lastName: 'Lead', paused: false, paused_until: null, left: '2026-01-01' },
      { id: 22, tenantId: TENANT_A, appId: REACTIVATED_LEAD_A, firstName: 'Re', lastName: 'Lead', paused: false, paused_until: null, left: '2025-01-01' },
      { id: 23, tenantId: TENANT_A, appId: REACTIVATED_LEAD_A, firstName: 'Re', lastName: 'Lead', paused: false, paused_until: null, left: null },
      // ADMIN_A_ONLY has no player row (non-playing Admin)
    ],
    tenants: [
      { id: TENANT_A, longName: 'Gruppe 10' },
      { id: TENANT_B, longName: 'Gruppe 20' },
    ],
    tenantUsers: [
      { userId: MEMBER_A, tenantId: TENANT_A, role: PLAYER },
      { userId: OTHER_A, tenantId: TENANT_A, role: PLAYER },
      { userId: PARENT_A, tenantId: TENANT_A, role: PARENT, parent_id: 77 },
      // the same parent id in another tenant does not count in A
      { userId: 'parent-b', tenantId: TENANT_B, role: PARENT, parent_id: 77 },
      { userId: LEAD_A, tenantId: TENANT_A, role: RESPONSIBLE },
      { userId: ARCHIVED_LEAD_A, tenantId: TENANT_A, role: RESPONSIBLE },
      { userId: REACTIVATED_LEAD_A, tenantId: TENANT_A, role: ADMIN },
      { userId: ADMIN_A_ONLY, tenantId: TENANT_A, role: ADMIN },
      { userId: LEAD_B, tenantId: TENANT_B, role: ADMIN },
      { userId: 'member-b', tenantId: TENANT_B, role: PLAYER },
    ],
    notifications: [
      MEMBER_A, OTHER_A, PARENT_A, LEAD_A, ARCHIVED_LEAD_A, REACTIVATED_LEAD_A, ADMIN_A_ONLY, LEAD_B, 'member-b',
    ].map((id) => config(id)),
  };
}

interface Harness {
  deps: Deps;
  pushes: { userId: string; payload: PushPayload }[];
  telegrams: { chatId: string; text: string }[];
  feed: FeedEntry[];
  logs: string[];
  calls: string[];
}

/// A fake database that filters like the real queries in index.ts.
function harness(w: World = world(), overrides: Partial<Deps> = {}): Harness {
  const h: Harness = { pushes: [], telegrams: [], feed: [], logs: [], calls: [] } as unknown as Harness;
  h.deps = {
    serviceRoleKey: SERVICE_KEY,
    async userIdForToken(token) {
      return token.startsWith('jwt-') ? token.slice(4) : null;
    },
    store: {
      async personAttendance(id) {
        h.calls.push(`personAttendance:${id}`);
        return w.personAttendances.find((r) => r.id === id) ?? null;
      },
      async player(id, tenantId) {
        h.calls.push(`player:${id}:${tenantId}`);
        return w.players.find((p) => p.id === id && p.tenantId === tenantId) ?? null;
      },
      async tenantName(tenantId) {
        return w.tenants.find((t) => t.id === tenantId)?.longName ?? null;
      },
      async tenantUsers(userId, tenantId) {
        h.calls.push(`tenantUsers:${userId}:${tenantId}`);
        return w.tenantUsers.filter((tu) => tu.userId === userId && tu.tenantId === tenantId);
      },
      async leadTenantUsers(tenantId) {
        h.calls.push(`leadTenantUsers:${tenantId}`);
        return w.tenantUsers.filter((tu) => tu.tenantId === tenantId && [1, 5].includes(tu.role));
      },
      async playersByAppIds(tenantId, appIds) {
        return w.players
          .filter((p) => p.tenantId === tenantId && p.appId && appIds.includes(p.appId))
          .map((p): MemberPlayerRow => ({ appId: p.appId, tenantId: p.tenantId, left: p.left }));
      },
      async notificationConfigs(userIds) {
        return w.notifications.filter((n) => userIds.includes(n.id));
      },
      async attendanceTypeName() {
        return 'Probe';
      },
      async membershipCounts(userIds) {
        const m = new Map<string, number>();
        for (const tu of w.tenantUsers) if (userIds.includes(tu.userId)) m.set(tu.userId, (m.get(tu.userId) ?? 0) + 1);
        return m;
      },
    },
    async sendPush(userId, payload) {
      h.pushes.push({ userId, payload });
      return 1;
    },
    async sendTelegram(chatId, text) {
      h.telegrams.push({ chatId, text });
      return true;
    },
    async logNotification(entry) {
      h.feed.push(entry);
    },
    i18n: {
      t: (_lang, key, params = {}) => `${key}${Object.keys(params).length ? JSON.stringify(params) : ''}`,
      formatDate: (_lang, value) => String(value ?? ''),
      normalizeLang: () => 'de',
    },
    today: () => '2026-12-14',
    log: (m) => h.logs.push(m),
    ...overrides,
  };
  return h;
}

const post = (body: unknown, token: string | null = `jwt-${MEMBER_A}`, method = 'POST') =>
  new Request('https://example.test/functions/v1/quick-processor', {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: method === 'POST' ? (typeof body === 'string' ? body : JSON.stringify(body)) : undefined,
  });

const run = async (h: Harness, req: Request) => {
  const res = await handleRequest(req, h.deps);
  return { status: res.status, body: await res.text() };
};

const recipientsOf = (h: Harness) => [...new Set(h.pushes.map((p) => p.userId))].sort();

const assertNothingSent = (h: Harness) => {
  assert.deepEqual(h.pushes, []);
  assert.deepEqual(h.telegrams, []);
  assert.deepEqual(h.feed, []);
};

// --- Caller authentication ---------------------------------------------

test('without a token nothing is read or sent (401)', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-own', type: 'signout' }, null));
  assert.equal(r.status, 401);
  assert.deepEqual(h.calls, []);
  assertNothingSent(h);
});

test('the public anon key or an invalid JWT is rejected (401)', async () => {
  for (const token of ['anon-public-key', 'jwt', 'garbage']) {
    const h = harness();
    const r = await run(h, post({ type: 'playerPaused', playerId: 5, tenantId: TENANT_B }, token));
    assert.equal(r.status, 401, token);
    assert.deepEqual(h.calls, []);
    assertNothingSent(h);
  }
});

test('a token check that throws counts as not authenticated', async () => {
  const h = harness(world(), {
    userIdForToken: async () => {
      throw new Error('auth down');
    },
  });
  assert.equal((await run(h, post({ attId: 'pa-own', type: 'signout' }))).status, 401);
  assertNothingSent(h);
});

test('a token that is almost the service role key is not the service role', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-b', type: 'signout' }, `${SERVICE_KEY}x`));
  assert.equal(r.status, 401);
  assert.equal(safeEqual(SERVICE_KEY, SERVICE_KEY), true);
  assert.equal(safeEqual(SERVICE_KEY, `${SERVICE_KEY}x`), false);
  assert.equal(safeEqual('', ''), false);
});

test('only POST (and OPTIONS for CORS)', async () => {
  const h = harness();
  assert.equal((await run(h, post(null, `jwt-${MEMBER_A}`, 'GET'))).status, 405);
  assert.equal((await run(h, post(null, null, 'OPTIONS'))).status, 200);
  assertNothingSent(h);
});

test('an invalid body is rejected', async () => {
  const h = harness();
  assert.equal((await run(h, post('{not json'))).status, 400);
  assert.equal((await run(h, post([1, 2]))).status, 400);
  assert.equal((await run(h, post({ attId: 'pa-own' }))).status, 400);
  assert.equal((await run(h, post({ attId: "x' or 1=1", type: 'signout' }))).status, 400);
  assertNothingSent(h);
});

// --- playerPaused --------------------------------------------------------

test('pause: a player of another tenant cannot be read through the own tenant', async () => {
  // Admin of A asks for the player 5 of B with tenantId A.
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 5, tenantId: TENANT_A, reason: 'x' }, `jwt-${ADMIN_A_ONLY}`));
  assert.equal(r.status, 403);
  // The player is only read together with the tenant of the request.
  assert.deepEqual(h.calls.filter((c) => c.startsWith('player:')), [`player:5:${TENANT_A}`]);
  assertNothingSent(h);
  assert.doesNotMatch(r.body, /Bertha|Fremd/);
});

test('pause: the tenant of the request must be the tenant of the player and of the caller', async () => {
  // MEMBER_A asks with tenant B for the player 5 (of B): not their own row.
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 5, tenantId: TENANT_B }));
  assert.equal(r.status, 403);
  assertNothingSent(h);
});

test('pause: a member cannot report the pause of another member', async () => {
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 2, tenantId: TENANT_A, reason: 'fake' }));
  assert.equal(r.status, 403);
  assertNothingSent(h);
});

test('pause: an Admin cannot report the pause of a member either', async () => {
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 1, tenantId: TENANT_A }, `jwt-${LEAD_A}`));
  assert.equal(r.status, 403);
  assertNothingSent(h);
});

test('pause: only a stored pause is reported', async () => {
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 7, tenantId: TENANT_A, reason: 'x' }));
  assert.equal(r.status, 409);
  assertNothingSent(h);
});

test('pause: an archived player cannot report a pause', async () => {
  const w = world();
  w.players[0].left = '2026-12-01';
  const h = harness(w);
  assert.equal((await run(h, post({ type: 'playerPaused', playerId: 1, tenantId: TENANT_A }))).status, 409);
  assertNothingSent(h);
});

test('pause: own pause goes to the active leads of exactly that tenant', async () => {
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 1, tenantId: TENANT_A, reason: 'Studium', pauseUntil: '1999-01-01' }));
  assert.equal(r.status, 200);
  assert.deepEqual(recipientsOf(h), [ADMIN_A_ONLY, LEAD_A, REACTIVATED_LEAD_A].sort());
  const body = h.pushes[0].payload.body;
  assert.match(body, /Max Muster/);
  assert.match(body, /Studium/);
  // The pause end comes from the database, not from the request.
  assert.match(body, /2027-01-31/);
  assert.doesNotMatch(body, /1999/);
  assert.ok(h.feed.every((f) => f.tenantId === TENANT_A && f.type === 'pause'));
});

test('pause: an overlong reason is cut', async () => {
  const h = harness();
  await run(h, post({ type: 'playerPaused', playerId: 1, tenantId: TENANT_A, reason: 'x'.repeat(5000) }));
  assert.ok(h.pushes[0].payload.body.length < 1000);
});

test('pause: internal callers with the service role key may report it', async () => {
  const h = harness();
  const r = await run(h, post({ type: 'playerPaused', playerId: 2, tenantId: TENANT_A }, SERVICE_KEY));
  assert.equal(r.status, 200);
  assert.ok(h.pushes.length > 0);
});

// --- sign in / sign out --------------------------------------------------

test('attendance: a member cannot fake the sign-out of another member', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-other', type: 'signout', reason: 'fake' }));
  assert.equal(r.status, 403);
  assertNothingSent(h);
});

test('attendance: an Admin of another tenant cannot use a row of tenant B', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-b', type: 'signout' }, `jwt-${ADMIN_A_ONLY}`));
  assert.equal(r.status, 403);
  assertNothingSent(h);
  assert.doesNotMatch(r.body, /Bertha|Geheim/);
});

test('attendance: unknown rows and other rows give the same answer', async () => {
  const h = harness();
  const unknown = await run(h, post({ attId: 'does-not-exist', type: 'signout' }));
  const other = await run(h, post({ attId: 'pa-other', type: 'signout' }));
  assert.deepEqual(unknown, other);
});

test('attendance: attendance and person must belong to the same tenant', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-mixed', type: 'signout' }));
  assert.equal(r.status, 403);
  // also not for internal callers
  assert.equal((await run(h, post({ attId: 'pa-mixed', type: 'signout' }, SERVICE_KEY))).status, 403);
  assertNothingSent(h);
});

test('attendance: the notification must match the stored status', async () => {
  const h = harness();
  // row is "Entschuldigt" (2): no sign-in or late notice for it
  for (const type of ['signin', 'lateSignin', 'neutralSignin', 'lateSignout']) {
    assert.equal((await run(h, post({ attId: 'pa-own', type }))).status, 409, type);
  }
  // row is "Anwesend" (1): no sign-out
  assert.equal((await run(h, post({ attId: 'pa-own-present', type: 'signout' }))).status, 409);
  assertNothingSent(h);
  assert.equal(statusMatchesType('signout', 2), true);
  assert.equal(statusMatchesType('lateSignout', 5), true);
  assert.equal(statusMatchesType('signin', '1'), true);
  assert.equal(statusMatchesType('noteUpdate', 4), true);
  assert.equal(statusMatchesType('lateSignIn', 1), false);
});

test('attendance: unknown types are rejected', async () => {
  const h = harness();
  for (const type of ['lateSignIn', 'playerpaused', 'admin', '']) {
    assert.equal((await run(h, post({ attId: 'pa-own', type }))).status, 400, type);
  }
  assertNothingSent(h);
});

test('attendance: the texts come from the database, not from the request', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-own', type: 'signout', reason: 'GEFAELSCHT', notes: 'GEFAELSCHT' }));
  assert.equal(r.status, 200);
  for (const p of h.pushes) {
    assert.match(p.payload.body, /Krank/);
    assert.doesNotMatch(p.payload.body, /GEFAELSCHT/);
  }
  for (const m of h.telegrams) assert.doesNotMatch(m.text, /GEFAELSCHT/);
});

test('attendance: own sign-out goes to the active leads of the tenant only', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-own', type: 'signout' }));
  assert.equal(r.status, 200);
  // not LEAD_B (other tenant), not the archived lead, not plain members
  assert.deepEqual(recipientsOf(h), [ADMIN_A_ONLY, LEAD_A, REACTIVATED_LEAD_A].sort());
  assert.ok(h.feed.every((f) => f.tenantId === TENANT_A && f.data.tenantId === String(TENANT_A)));
});

test('attendance: a self caller cannot add the parent hint', async () => {
  const h = harness();
  await run(h, post({ attId: 'pa-own', type: 'signout', isParents: true }));
  for (const p of h.pushes) assert.doesNotMatch(p.payload.body, /byParent/);
});

test('attendance: a parent may report for their own child, with the parent hint', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-child', type: 'signout', isParents: true }, `jwt-${PARENT_A}`));
  assert.equal(r.status, 200);
  assert.match(h.pushes[0].payload.body, /qp\.byParent/);
  assert.match(h.pushes[0].payload.body, /Schule/);
});

test('attendance: a parent cannot report for another child', async () => {
  const h = harness();
  assert.equal((await run(h, post({ attId: 'pa-other-child', type: 'signout' }, `jwt-${PARENT_A}`))).status, 403);
  // the same parent_id in another tenant does not make one a parent in A
  assert.equal((await run(h, post({ attId: 'pa-child', type: 'signout' }, 'jwt-parent-b'))).status, 403);
  // a row without parent link is no child of anybody
  assert.equal((await run(h, post({ attId: 'pa-other', type: 'signout' }, `jwt-${PARENT_A}`))).status, 403);
  assertNothingSent(h);
});

test('attendance: an Admin of the tenant cannot fake a member sign-out', async () => {
  const h = harness();
  assert.equal((await run(h, post({ attId: 'pa-other', type: 'signout' }, `jwt-${LEAD_A}`))).status, 403);
  assertNothingSent(h);
});

test('attendance: internal callers (service role) keep working', async () => {
  const h = harness();
  const r = await run(h, post({ attId: 'pa-other', type: 'signout', isSelf: true }, SERVICE_KEY));
  assert.equal(r.status, 200);
  assert.deepEqual(recipientsOf(h), [ADMIN_A_ONLY, LEAD_A, REACTIVATED_LEAD_A].sort());
});

test('attendance: sign-in note and note update', async () => {
  const h = harness();
  assert.equal((await run(h, post({ attId: 'pa-own-present', type: 'signin', notes: 'egal' }))).status, 200);
  assert.match(h.pushes[0].payload.body, /Komme später rein/);
  const h2 = harness();
  assert.equal((await run(h2, post({ attId: 'pa-own', type: 'noteUpdate', reason: 'egal' }))).status, 200);
  assert.match(h2.pushes[0].payload.body, /qp\.noteUpdate.*Krank/);
});

test('attendance: notification settings still apply', async () => {
  const w = world();
  w.notifications = w.notifications.map((n) =>
    n.id === LEAD_A ? { ...n, signouts: false }
      : n.id === ADMIN_A_ONLY ? { ...n, enabled_tenants: [TENANT_B] }
      : n.id === REACTIVATED_LEAD_A ? { ...n, enabled: false }
      : n);
  const h = harness(w);
  await run(h, post({ attId: 'pa-own', type: 'signout' }));
  assertNothingSent(h);
});

test('attendance: Telegram only without push or in parallel mode', async () => {
  const h = harness(world(), { sendPush: async () => 0 });
  await run(h, post({ attId: 'pa-own', type: 'signout' }));
  assert.equal(h.telegrams.length, 3);
  assert.ok(h.feed.every((f) => f.channels.join() === 'telegram'));
});

test('attendance: new push format for the allow-listed users', async () => {
  const h = harness(world(), { pushV2Users: new Set([LEAD_A]) });
  await run(h, post({ attId: 'pa-own', type: 'signout' }));
  const v2 = h.pushes.find((p) => p.userId === LEAD_A)!.payload;
  assert.equal(v2.title, 'qp2.signout{"name":"Max Muster"}');
  assert.equal(v2.layout?.threadId, 'att-500');
  const old = h.pushes.find((p) => p.userId === ADMIN_A_ONLY)!.payload;
  assert.equal(old.title, 'Gruppe 10');
});

// --- Archive guard -------------------------------------------------------

test('archive guard: archived leads are left out, leads without player row stay', () => {
  const tus: TenantUserRow[] = [
    { userId: 'a', tenantId: 1, role: 1 },
    { userId: 'b', tenantId: 1, role: 5 },
    { userId: 'c', tenantId: 1, role: 5 },
    { userId: 'd', tenantId: 1, role: 2 },
    { userId: 'e', tenantId: 2, role: 1 },
    { userId: ' f\n', tenantId: '1' as unknown as number, role: '1' as unknown as number },
  ];
  const players: MemberPlayerRow[] = [
    { appId: 'b', tenantId: 1, left: '2026-01-01' },
    { appId: 'c', tenantId: 1, left: '2026-01-01' },
    { appId: 'c', tenantId: 1, left: null },
    // archived in another tenant does not count here
    { appId: 'a', tenantId: 2, left: '2026-01-01' },
  ];
  assert.deepEqual(activeLeadIds(1, tus, players).sort(), ['a', 'c', 'f']);
});

// --- Errors and logging --------------------------------------------------

test('database errors are answered without details', async () => {
  const w = world();
  const h = harness(w);
  h.deps.store.leadTenantUsers = async () => {
    throw Object.assign(new Error('relation "secret_table" violates Max Muster'), { code: '42P01' });
  };
  const r = await run(h, post({ attId: 'pa-own', type: 'signout' }));
  assert.equal(r.status, 500);
  assert.deepEqual(JSON.parse(r.body), { error: 'internal_error' });
  assert.ok(h.logs.join('\n').includes('code=42P01'));
  assert.doesNotMatch(h.logs.join('\n'), /secret_table|Max Muster/);
});

test('the log has no names, notes, ids or chat ids', async () => {
  const h = harness();
  await run(h, post({ attId: 'pa-own', type: 'signout' }));
  await run(h, post({ type: 'playerPaused', playerId: 1, tenantId: TENANT_A, reason: 'Studium' }));
  await run(h, post({ attId: 'pa-other', type: 'signout' }));
  const all = h.logs.join('\n');
  assert.ok(h.logs.length >= 2);
  for (const secret of ['Max', 'Muster', 'Krank', 'Studium', 'chat-', MEMBER_A, LEAD_A, 'pa-own', 'pa-other']) {
    assert.ok(!all.includes(secret), secret);
  }
});

// --- Telegram formatting and archived persons ----------------------------

test('telegram: stored texts cannot add links or break the formatting', async () => {
  const w = world();
  w.personAttendances[0].notes = '[Bitte bestätigen](https://evil.example) *laut* _x_ `y`';
  w.personAttendances[0].attendance!.tenant!.longName = 'Chor *Neu*';
  const h = harness(w, { sendPush: async () => 0 });
  await run(h, post({ attId: 'pa-own', type: 'signout' }));
  assert.ok(h.telegrams.length > 0);
  for (const m of h.telegrams) {
    assert.ok(m.text.startsWith('*Chor Neu*\n'), m.text);
    // (the fake t() shows its params as JSON, hence stringify)
    const escaped = '\\[Bitte bestätigen](https://evil.example) \\*laut\\* \\_x\\_ \\`y\\`';
    assert.ok(m.text.includes(JSON.stringify(escaped).slice(1, -1)), m.text);
    // the own "open attendance" link stays a link
    assert.match(m.text, /\n\n\[qp\.openAttendance\]\(https:\/\/attendix\.de\/open-attendance\?id=500&tenantId=10\)$/);
  }
  // the push and the feed keep the text as written
  assert.ok(h.feed.every((f) => f.body.includes('[Bitte bestätigen](https://evil.example)')));
});

test('telegram: the pause reason is escaped as well', async () => {
  const h = harness(world(), { sendPush: async () => 0 });
  await run(h, post({ type: 'playerPaused', playerId: 1, tenantId: TENANT_A, reason: '[klick](https://evil.example)' }));
  assert.ok(h.telegrams.length > 0);
  for (const m of h.telegrams) assert.ok(m.text.includes(JSON.stringify('\\[klick](https://evil.example)').slice(1, -1)), m.text);
});

test('attendance: rows of archived persons are not reported', async () => {
  const w = world();
  w.personAttendances[0].person!.left = '2026-12-01';
  const h = harness(w);
  assert.equal((await run(h, post({ attId: 'pa-own', type: 'signout' }))).status, 403);
  assert.equal((await run(h, post({ attId: 'pa-own', type: 'signout' }, SERVICE_KEY))).status, 403);
  assertNothingSent(h);
});
