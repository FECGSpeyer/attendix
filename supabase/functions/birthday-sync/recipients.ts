// Who gets the birthday notification of one tenant (pure, no imports, so it
// can be tested with `node --test`, see recipients.test.ts).

export interface BirthdayTenantUser {
  userId: string;
  tenantId: number;
  role: number;
}

export interface BirthdayPerson {
  tenantId: number;
  appId: string | null;
}

export interface BirthdayNotificationConfig {
  id: string;
  telegram_chat_id: string | null;
  push_enabled: boolean | null;
  enabled_tenants: number[] | null;
}

/// Only Admins and Verantwortliche see the birthdays of a tenant (Heute in
/// Attendix, the Ionic dashboard), so only they get its birthday list.
export const BIRTHDAY_LIST_ROLES = [1, 5]; // ADMIN, RESPONSIBLE

/// Beobachter get no birthday notification at all (not even their own).
const VIEWER_ROLE = 3;

/// UUIDs stored with embedded newlines/spaces are stripped (see index.ts).
const normalizeId = (id: string): string => id.replace(/\s+/g, '');

/// What one recipient gets: `list` = today's birthdays of the tenant (only
/// Admins/Verantwortliche), `self` = only the own birthday wish ([entry]).
export type BirthdayRecipient<T, B> =
  | { config: T; kind: 'list' }
  | { config: T; kind: 'self'; entry: B };

/// The recipients of the birthday notification of [tenantId]: the user must
/// be a member of exactly this tenant and either Admin/Verantwortliche there (the
/// list of today's birthdays) or one of today's birthday persons of this
/// tenant (only the own birthday wish – also for an Admin/Verantwortliche, as
/// before). A role in another tenant never counts. Channels and
/// `enabled_tenants` (empty = all tenants) apply as before.
export function birthdayRecipients<
  T extends BirthdayNotificationConfig,
  B extends BirthdayPerson,
>(
  tenantId: number,
  tenantUsers: BirthdayTenantUser[],
  tenantBirthdays: B[],
  configs: T[],
): BirthdayRecipient<T, B>[] {
  // bigint columns may come back as strings: compare ids as numbers.
  const tenant = Number(tenantId);
  const birthdayByAppId = new Map<string, B>();
  for (const b of tenantBirthdays) {
    if (Number(b.tenantId) !== tenant || !b.appId) continue;
    const appId = normalizeId(b.appId);
    if (appId && !birthdayByAppId.has(appId)) birthdayByAppId.set(appId, b);
  }

  const leads = new Set<string>();
  const members = new Set<string>();
  for (const tu of tenantUsers) {
    if (Number(tu.tenantId) !== tenant) continue;
    const role = Number(tu.role);
    if (role === VIEWER_ROLE) continue;
    const userId = normalizeId(tu.userId);
    members.add(userId);
    if (BIRTHDAY_LIST_ROLES.includes(role)) leads.add(userId);
  }

  const result: BirthdayRecipient<T, B>[] = [];
  for (const config of configs) {
    // Must have at least one notification channel
    if (!config.telegram_chat_id && !config.push_enabled) continue;

    // enabled_tenants null or empty = all tenants, otherwise this tenant must be in it
    if (config.enabled_tenants && config.enabled_tenants.length > 0 &&
        !config.enabled_tenants.map(Number).includes(tenant)) continue;

    // Must be a member of exactly this tenant
    const userId = normalizeId(config.id);
    if (!members.has(userId)) continue;

    const entry = birthdayByAppId.get(userId);
    if (entry) {
      result.push({ config, kind: 'self', entry });
    } else if (leads.has(userId)) {
      result.push({ config, kind: 'list' });
    }
  }
  return result;
}
