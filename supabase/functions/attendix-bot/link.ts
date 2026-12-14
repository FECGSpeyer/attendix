// Linking a Telegram chat to an Attendix account (attendix-bot).
//
// The app asks the bot for a link (POST { action: 'link_token' } with the
// user's JWT). The bot creates a random one-time token for exactly that
// account, keeps only its SHA-256 hash in telegram_link_tokens
// (supabase/sql/telegram_link_tokens.sql) and answers
// https://t.me/<bot>?start=<token>. Telegram then posts "/start <token>" and
// the bot links the chat to the account the token was made for, once, and
// only within LINK_TOKEN_TTL_MS.
//
// Before, the link was https://t.me/<bot>?start=<userId>: anyone who knew an
// account id (members can read the appId of the other members) could move
// that account's Telegram notifications to their own chat. Such links (and
// every other parameter that is no token) are refused now; links that exist
// stay as they are.
//
// No Deno or Supabase imports here, so `node --test` can run link.test.ts.

export const LINK_TOKEN_TTL_MS = 15 * 60 * 1000;

/** Used and expired tokens are deleted this long after they expired. */
export const LINK_TOKEN_KEEP_MS = 24 * 60 * 60 * 1000;

/** "l" + 32 random bytes, base64url: 44 of the 64 characters Telegram allows for start. */
const TOKEN_RE = /^l[A-Za-z0-9_-]{43}$/;
const START_RE = /^\/start(?:@\w+)?(?:\s+(\S+))?\s*$/;

export type StartPayload =
  | { kind: 'none' }
  | { kind: 'token'; token: string }
  | { kind: 'invalid' };

/** "/start" alone, "/start <token>", or anything else after /start (old userId links). */
export function parseStartPayload(text: string): StartPayload {
  const m = START_RE.exec(text.trim());
  if (!m) { return { kind: 'invalid' }; }
  const param = m[1];
  if (!param) { return { kind: 'none' }; }
  return TOKEN_RE.test(param) ? { kind: 'token', token: param } : { kind: 'invalid' };
}

function base64url(bytes: Uint8Array): string {
  return btoa(String.fromCharCode(...bytes)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export function newLinkToken(): string {
  return 'l' + base64url(crypto.getRandomValues(new Uint8Array(32)));
}

export async function hashLinkToken(token: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(token));
  return Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2, '0')).join('');
}

/** Database access of the link flow (service role); index.ts implements it with supabase-js. */
export interface LinkTokenStore {
  /** Deletes the account's unused tokens and every token that expired before [expiredBefore]. */
  deleteOldTokens(userId: string, expiredBefore: string): Promise<void>;
  insertToken(row: { token_hash: string; user_id: string; expires_at: string }): Promise<void>;
  /**
   * Marks the token as used in one statement, but only when it is unused and
   * not expired at [now]; returns its account, else null.
   */
  consumeToken(tokenHash: string, now: string): Promise<string | null>;
  /** Stores the chat for the account; found = the account has a notifications row. */
  setChatId(userId: string, chatId: string): Promise<{ found: boolean; language: string | null }>;
}

export async function issueLinkToken(
  store: LinkTokenStore,
  userId: string,
  botUsername: string,
  now: Date = new Date(),
): Promise<{ url: string; expiresAt: string }> {
  if (!userId) { throw new Error('userId required'); }
  await store.deleteOldTokens(userId, new Date(now.getTime() - LINK_TOKEN_KEEP_MS).toISOString());
  const token = newLinkToken();
  const expiresAt = new Date(now.getTime() + LINK_TOKEN_TTL_MS).toISOString();
  await store.insertToken({ token_hash: await hashLinkToken(token), user_id: userId, expires_at: expiresAt });
  return { url: `https://t.me/${botUsername}?start=${token}`, expiresAt };
}

export type LinkOutcome = 'welcome' | 'invalid' | 'linked' | 'notFound';

/** Handles "/start …" in a private chat. Database errors are thrown. */
export async function linkTelegramChat(
  store: LinkTokenStore,
  text: string,
  chatId: number,
  now: Date = new Date(),
): Promise<{ outcome: LinkOutcome; language: string | null; userId: string | null }> {
  const payload = parseStartPayload(text);
  if (payload.kind === 'none') { return { outcome: 'welcome', language: null, userId: null }; }
  if (payload.kind === 'invalid') { return { outcome: 'invalid', language: null, userId: null }; }
  const userId = await store.consumeToken(await hashLinkToken(payload.token), now.toISOString());
  if (!userId) { return { outcome: 'invalid', language: null, userId: null }; }
  const { found, language } = await store.setChatId(userId, String(chatId));
  return { outcome: found ? 'linked' : 'notFound', language, userId: found ? userId : null };
}

/** "anna@example.org" → "an***@example.org"; null when it is no e-mail address. */
export function maskEmail(email: string | null | undefined): string | null {
  const m = /^([^@\s]+)@([^@\s]+)$/.exec(String(email ?? '').trim());
  if (!m) { return null; }
  return `${m[1].slice(0, Math.min(2, m[1].length - 1 || 1))}***@${m[2]}`;
}

const LINKED_ACCOUNT: Record<string, string> = {
  de: 'Konto: {email}. Nicht dein Konto? Trenne Telegram in Attendix unter Benachrichtigungen.',
  en: 'Account: {email}. Not your account? Disconnect Telegram in Attendix under Notifications.',
};

/**
 * Names the linked account in the bot's answer, so whoever opened a link
 * that was forwarded to them sees whose notifications they now get.
 */
export function linkedAccountText(lang: string, maskedEmail: string): string {
  return (LINKED_ACCOUNT[lang] ?? LINKED_ACCOUNT.de).replace('{email}', maskedEmail);
}

function sameText(a: string, b: string): boolean {
  if (a.length !== b.length) { return false; }
  let diff = 0;
  for (let i = 0; i < a.length; i++) { diff |= a.charCodeAt(i) ^ b.charCodeAt(i); }
  return diff === 0;
}

/**
 * Telegram updates must carry X-Telegram-Bot-Api-Secret-Token (secret_token of
 * setWebhook). Without a configured TELEGRAM_WEBHOOK_SECRET every update is
 * refused: otherwise anyone could post forged updates (e.g. card taps in the
 * name of another Telegram user).
 */
export function webhookAuthorized(secret: string | undefined | null, header: string | null): boolean {
  if (!secret || !header) { return false; }
  return sameText(secret, header);
}

const LINK_INVALID: Record<string, string> = {
  de: 'Dieser Link ist ungültig, abgelaufen oder wurde schon benutzt. Öffne in Attendix die Benachrichtigungen, '
    + 'tippe bei Telegram auf „Verbinden“ und dann auf „Telegram öffnen“. Der Link gilt 15 Minuten. '
    + 'Nutzt du eine ältere Version von Attendix, aktualisiere sie bitte zuerst.',
  en: 'This link is invalid, has expired or was already used. In Attendix, open Notifications, tap “Connect” '
    + 'next to Telegram and then “Open Telegram”. The link is valid for 15 minutes. '
    + 'If you use an older version of Attendix, please update it first.',
};

export function linkInvalidText(lang: string): string {
  return LINK_INVALID[lang] ?? LINK_INVALID.de;
}
