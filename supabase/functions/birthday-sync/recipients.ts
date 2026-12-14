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
}

export interface BirthdayNotificationConfig {
  id: string | null;
  telegram_chat_id: string | null;
  push_enabled: boolean | null;
  enabled_tenants: (number | string)[] | null;
}

/// Only Admins and Verantwortliche see the birthdays of a tenant (Heute in
/// Attendix, the Ionic dashboard), so only they get its birthday list.
export const BIRTHDAY_LIST_ROLES = [1, 5]; // ADMIN, RESPONSIBLE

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
/// next to an old archived one (reactivated) is not archived.
export function archivedAccounts(players: BirthdayPlayerLink[], tenantId: number): Set<string> {
  const tenant = Number(tenantId);
  const archived = new Set<string>();
  const active = new Set<string>();
  for (const p of players) {
    if (Number(p.tenantId) !== tenant || !p.appId) continue;
    const appId = normalizeId(p.appId);
    if (!appId) continue;
    if (p.left == null) active.add(appId);
    else archived.add(appId);
  }
  for (const appId of active) archived.delete(appId);
  return archived;
}

/// What one recipient gets: `list` = today's birthdays of the tenant (only
/// Admins/Verantwortliche), `self` = only the own birthday wish. [entry] is
/// null when several of today's birthday persons share the account (the
/// wish then names no age).
export type BirthdayRecipient<T, B> =
  | { config: T; kind: 'list' }
  | { config: T; kind: 'self'; entry: B | null };

export interface BirthdayRecipientInput<T, B> {
  tenantId: number;
  /// tenantUsers rows of the tenant(s): the leads plus the birthday persons.
  tenantUsers: BirthdayTenantUser[];
  /// Today's birthdays (all tenants are fine, filtered here).
  birthdays: B[];
  /// `player` rows of the recipient accounts, for the archive state.
  players: BirthdayPlayerLink[];
  configs: T[];
}

/// The recipients of the birthday notification of [tenantId]: the user must
/// be a member of exactly this tenant, not archived there, and either
/// Admin/Verantwortliche there (the list of today's birthdays) or one of
/// today's birthday persons of this tenant (only the own birthday wish – also
/// for an Admin/Verantwortliche, as before). A role in another tenant never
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

    if (wishes.has(userId)) {
      seen.add(userId);
      result.push({ config, kind: 'self', entry: birthdayByAppId.get(userId) ?? null });
    } else if (leads.has(userId) && birthdays.length > 0) {
      seen.add(userId);
      result.push({ config, kind: 'list' });
    }
  }
  return result;
}
