// Who gets the birthday notification of one tenant (pure, no imports, so it
// can be tested with `node --test`, see recipients.test.ts).

export interface BirthdayTenantUser {
  userId: string | null;
  tenantId: number;
  role: number;
}

export interface BirthdayPerson {
  tenantId: number;
  appId: string | null;
  /// Unconfirmed applicant (player.pending): never in a list, no wish.
  pending?: boolean | null;
}

/// A `player` row of a member account (archive state per tenant).
export interface BirthdayPlayerLink {
  tenantId: number;
  appId: string | null;
  left: string | null;
  /// Unconfirmed application (pending not false): never makes an account
  /// active, so it cannot bring back an archived former lead.
  pending?: boolean | null;
}

export interface BirthdayNotificationConfig {
  id: string | null;
  telegram_chat_id: string | null;
  push_enabled: boolean | null;
  enabled_tenants: (number | string)[] | null;
  /// General switch; missing (older callers that filtered on it) = on.
  birthdays?: boolean | null;
  /// Switches per group: {"<tenantId>": {"birthdays": false, …}} (see
  /// _shared/notification-topics.ts, inlined because this file has no imports).
  tenant_settings?: unknown;
}

/// Whether [config] wants birthday notifications of [tenantId]: the group's
/// own value, else the general `birthdays` column (null = off, as the old
/// `.eq('birthdays', true)` filter; missing = on).
export function wantsBirthdays(config: BirthdayNotificationConfig, tenantId: number): boolean {
  const general = config.birthdays === undefined ? true : config.birthdays === true;
  const settings = config.tenant_settings;
  if (!settings || typeof settings !== 'object' || Array.isArray(settings)) return general;
  const group = (settings as Record<string, unknown>)[String(Number(tenantId))];
  if (!group || typeof group !== 'object' || Array.isArray(group)) return general;
  const value = (group as Record<string, unknown>).birthdays;
  return typeof value === 'boolean' ? value : general;
}

/// Who gets the list of today's birthdays of a tenant, as in the old app:
/// every member who has the "Geburtstage" switch on (the switch is the
/// opt-in), i.e. Admin (1), Spieler (2), Helfer (4), Verantwortliche (5),
/// Eltern (6), Stimmführer (8) and its Helfer (9). Beobachter (3),
/// applicants (7), none (99) and any unknown role get no list.
export const BIRTHDAY_LIST_ROLES = [1, 2, 4, 5, 6, 8, 9];

/// Only members get their own birthday wish (allowlist): Admin (1), Spieler
/// (2), Helfer (4), Verantwortliche (5), Stimmführer (8) and its Helfer (9).
/// Beobachter (3), Eltern (6), applicants (7), none (99) and any unknown role
/// get none.
export const WISH_ROLES = [1, 2, 4, 5, 8, 9];

/// UUIDs: stray whitespace (embedded newlines/spaces) is stripped and the
/// letters lowercased, so the same account always gives the same key. A
/// missing or non-string id gives '' (the caller skips it).
export const normalizeId = (id: unknown): string =>
  typeof id === 'string' ? id.replace(/\s+/g, '').toLowerCase() : '';

/// A normalized UUID (8-4-4-4-12 hex). Only these go into `.in(...)` filters
/// on uuid columns: one broken id there fails the whole query with 22P02 and
/// with it the run of every tenant.
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
export const isUuid = (id: string): boolean => UUID.test(id);

/// The distinct normalized UUIDs of [ids]; empty, missing and malformed ids
/// are dropped ([dropped] counts the malformed ones for the log).
export function uuidsOnly(ids: unknown[]): { ids: string[]; dropped: number } {
  const out = new Set<string>();
  let dropped = 0;
  for (const raw of ids) {
    const id = normalizeId(raw);
    if (!id) continue;
    if (isUuid(id)) out.add(id);
    else dropped++;
  }
  return { ids: [...out], dropped };
}

/// `enabled_tenants` as the app writes it: null/missing = every tenant
/// (older configs), a list = exactly these tenants, so [] = none. Anything
/// else (not a list) counts as none (fails closed). Ids may be strings.
export function tenantEnabled(enabledTenants: unknown, tenantId: number): boolean {
  if (enabledTenants == null) return true;
  if (!Array.isArray(enabledTenants)) return false;
  const tenant = Number(tenantId);
  return enabledTenants.some((t) => Number(t) === tenant);
}

/// Today's birthdays of [tenantId] that may be shown: other tenants and
/// unconfirmed applicants are dropped. bigint ids may come back as strings.
export function birthdaysOfTenant<B extends BirthdayPerson>(all: B[], tenantId: number): B[] {
  const tenant = Number(tenantId);
  return all.filter((b) => Number(b.tenantId) === tenant && b.pending !== true);
}

/// Accounts of [tenantId] that only have archived `player` rows there
/// (left set, no active row): handed over or archived former members. An
/// account without any player row (non-playing Admin) or with an active row
/// next to an old archived one (reactivated) is not archived. Active means
/// left null AND pending false: an unconfirmed (or unknown) application next
/// to the archived row keeps the account archived (fails closed).
export function archivedAccounts(players: BirthdayPlayerLink[], tenantId: number): Set<string> {
  const tenant = Number(tenantId);
  const archived = new Set<string>();
  const active = new Set<string>();
  for (const p of players) {
    if (Number(p.tenantId) !== tenant || !p.appId) continue;
    const appId = normalizeId(p.appId);
    if (!appId) continue;
    if (p.left != null) archived.add(appId);
    else if (p.pending === false) active.add(appId);
  }
  for (const appId of active) archived.delete(appId);
  return archived;
}

/// What one recipient gets: `list` = today's birthdays of the tenant (members
/// in BIRTHDAY_LIST_ROLES), `self` = only the own birthday wish. [entry] is
/// null when several of today's birthday persons share the account (the
/// wish then names no age).
export type BirthdayRecipient<T, B> =
  | { config: T; kind: 'list' }
  | { config: T; kind: 'self'; entry: B | null };

export interface BirthdayRecipientInput<T, B> {
  tenantId: number;
  /// tenantUsers rows of the tenant(s): the members of BIRTHDAY_LIST_ROLES plus the birthday persons.
  tenantUsers: BirthdayTenantUser[];
  /// Today's birthdays (all tenants are fine, filtered here).
  birthdays: B[];
  /// `player` rows of the recipient accounts, for the archive state.
  players: BirthdayPlayerLink[];
  configs: T[];
}

/// The recipients of the birthday notification of [tenantId]: the user must
/// be a member of exactly this tenant, not archived there, and either
/// in BIRTHDAY_LIST_ROLES there (the list of today's birthdays) or one of
/// today's birthday persons of this tenant (only the own birthday wish – also
/// for a list role, as before). A role in another tenant never
/// counts. A recipient needs a channel and this tenant in `enabled_tenants`
/// (see tenantEnabled). Rows without a usable user id are skipped.
export function birthdayRecipients<
  T extends BirthdayNotificationConfig,
  B extends BirthdayPerson,
>(input: BirthdayRecipientInput<T, B>): BirthdayRecipient<T, B>[] {
  const tenant = Number(input.tenantId);
  const birthdays = birthdaysOfTenant(input.birthdays, tenant);
  const archived = archivedAccounts(input.players, tenant);

  // appId -> its birthday entry; null when several entries share the account.
  const birthdayByAppId = new Map<string, B | null>();
  for (const b of birthdays) {
    if (!b.appId) continue;
    const appId = normalizeId(b.appId);
    if (!appId) continue;
    birthdayByAppId.set(appId, birthdayByAppId.has(appId) ? null : b);
  }

  const leads = new Set<string>();
  const wishes = new Set<string>();
  for (const tu of input.tenantUsers) {
    if (Number(tu.tenantId) !== tenant) continue;
    const userId = normalizeId(tu.userId);
    if (!userId || archived.has(userId)) continue;
    const role = Number(tu.role);
    if (BIRTHDAY_LIST_ROLES.includes(role)) leads.add(userId);
    if (WISH_ROLES.includes(role) && birthdayByAppId.has(userId)) wishes.add(userId);
  }

  const result: BirthdayRecipient<T, B>[] = [];
  const seen = new Set<string>();
  for (const config of input.configs) {
    const userId = normalizeId(config.id);
    if (!userId || seen.has(userId)) continue;

    // Must have at least one notification channel ('' = Telegram disconnected)
    if (!config.telegram_chat_id && !config.push_enabled) continue;

    if (!tenantEnabled(config.enabled_tenants, tenant)) continue;
    if (!wantsBirthdays(config, tenant)) continue;

    if (wishes.has(userId)) {
      seen.add(userId);
      result.push({ config, kind: 'self', entry: birthdayByAppId.get(userId) ?? null });
    } else if (leads.has(userId) && !birthdayByAppId.has(userId) && birthdays.length > 0) {
      // A birthday person never gets the list (also an Elternteil, who gets
      // no own wish either).
      seen.add(userId);
      result.push({ config, kind: 'list' });
    }
  }
  return result;
}
