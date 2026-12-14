// Checks of the Telegram account link (link.ts): taking over another account,
// expired and reused tokens, old userId links and the webhook secret.
// Run: node --experimental-strip-types --test supabase/functions/attendix-bot/link.test.ts
//  or: deno test supabase/functions/attendix-bot/link.test.ts
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  hashLinkToken,
  issueLinkToken,
  LINK_TOKEN_KEEP_MS,
  LINK_TOKEN_TTL_MS,
  linkedAccountText,
  linkInvalidText,
  linkTelegramChat,
  maskEmail,
  parseStartPayload,
  webhookAuthorized,
} from "./link.ts";
import type { LinkTokenStore } from "./link.ts";

const ADMIN = "11111111-1111-4111-8111-111111111111";
const MEMBER = "22222222-2222-4222-8222-222222222222";
const NO_SETTINGS = "33333333-3333-4333-8333-333333333333";
const ADMIN_CHAT = 1001;
const ATTACKER_CHAT = 6666;
const BOT = "attendix_bot";

type TokenRow = { token_hash: string; user_id: string; expires_at: string; used_at: string | null };

/** In-memory telegram_link_tokens + notifications with the semantics of the queries in index.ts. */
function memoryStore() {
  const tokens: TokenRow[] = [];
  const notifications = new Map<string, { telegram_chat_id: string; language: string | null }>([
    [ADMIN, { telegram_chat_id: String(ADMIN_CHAT), language: "de" }],
    [MEMBER, { telegram_chat_id: "", language: "en" }],
  ]);
  const store: LinkTokenStore = {
    async deleteOldTokens(userId, expiredBefore) {
      for (let i = tokens.length - 1; i >= 0; i--) {
        const row = tokens[i];
        if ((row.user_id === userId && row.used_at === null) || row.expires_at < expiredBefore) tokens.splice(i, 1);
      }
    },
    async insertToken(row) {
      tokens.push({ ...row, used_at: null });
    },
    async consumeToken(tokenHash, now) {
      const row = tokens.find((r) => r.token_hash === tokenHash && r.used_at === null && r.expires_at > now);
      if (!row) return null;
      row.used_at = now;
      return row.user_id;
    },
    async setChatId(userId, chatId) {
      const row = notifications.get(userId);
      if (!row) return { found: false, language: null };
      row.telegram_chat_id = chatId;
      return { found: true, language: row.language };
    },
  };
  return { store, tokens, notifications };
}

const startOf = (url: string) => `/start ${new URL(url).searchParams.get("start")}`;

test("the link carries a one-time token, never the account id", async () => {
  const { store, tokens } = memoryStore();
  const now = new Date("2026-12-14T10:00:00Z");
  const { url, expiresAt } = await issueLinkToken(store, MEMBER, BOT, now);
  const token = new URL(url).searchParams.get("start")!;
  assert.match(url, /^https:\/\/t\.me\/attendix_bot\?start=l[A-Za-z0-9_-]{43}$/);
  assert.ok(!url.includes(MEMBER));
  assert.ok(token.length <= 64, "Telegram allows at most 64 characters");
  assert.equal(expiresAt, new Date(now.getTime() + LINK_TOKEN_TTL_MS).toISOString());
  // Only the hash is stored.
  assert.equal(tokens.length, 1);
  assert.equal(tokens[0].token_hash, await hashLinkToken(token));
  assert.notEqual(tokens[0].token_hash, token);
  assert.equal(tokens[0].user_id, MEMBER);
});

test("a token links exactly the account it was made for", async () => {
  const { store, notifications } = memoryStore();
  const now = new Date("2026-12-14T10:00:00Z");
  const { url } = await issueLinkToken(store, MEMBER, BOT, now);
  const result = await linkTelegramChat(store, startOf(url), 4242, new Date(now.getTime() + 60_000));
  assert.deepEqual(result, { outcome: "linked", language: "en", userId: MEMBER });
  assert.equal(notifications.get(MEMBER)!.telegram_chat_id, "4242");
  assert.equal(notifications.get(ADMIN)!.telegram_chat_id, String(ADMIN_CHAT));
});

test("hijack: /start <admin's userId> no longer moves the admin's Telegram", async () => {
  const { store, notifications } = memoryStore();
  for (const text of [`/start ${ADMIN}`, `/start ${ADMIN.toUpperCase()}`, `/start@attendix_bot ${ADMIN}`]) {
    const result = await linkTelegramChat(store, text, ATTACKER_CHAT);
    assert.equal(result.outcome, "invalid", text);
  }
  assert.equal(notifications.get(ADMIN)!.telegram_chat_id, String(ADMIN_CHAT));
});

test("hijack: a member's own token never links the admin", async () => {
  const { store, notifications } = memoryStore();
  const { url } = await issueLinkToken(store, MEMBER, BOT);
  await linkTelegramChat(store, startOf(url), ATTACKER_CHAT);
  assert.equal(notifications.get(ADMIN)!.telegram_chat_id, String(ADMIN_CHAT));
  assert.equal(notifications.get(MEMBER)!.telegram_chat_id, String(ATTACKER_CHAT));
});

test("hijack: made-up or altered tokens are refused", async () => {
  const { store, notifications } = memoryStore();
  const { url } = await issueLinkToken(store, ADMIN, BOT);
  const real = new URL(url).searchParams.get("start")!;
  const altered = real.slice(0, -1) + (real.endsWith("A") ? "B" : "A");
  for (const text of [`/start ${altered}`, `/start l${"A".repeat(43)}`, `/start ${real}x`, `/start ${real.slice(1)}`]) {
    assert.equal((await linkTelegramChat(store, text, ATTACKER_CHAT)).outcome, "invalid", text);
  }
  assert.equal(notifications.get(ADMIN)!.telegram_chat_id, String(ADMIN_CHAT));
});

test("an expired token is refused", async () => {
  const { store, notifications } = memoryStore();
  const now = new Date("2026-12-14T10:00:00Z");
  const { url } = await issueLinkToken(store, MEMBER, BOT, now);
  const later = new Date(now.getTime() + LINK_TOKEN_TTL_MS);
  assert.equal((await linkTelegramChat(store, startOf(url), 4242, later)).outcome, "invalid");
  assert.equal(notifications.get(MEMBER)!.telegram_chat_id, "");
});

test("a used token cannot be used again (not even by another chat)", async () => {
  const { store, notifications } = memoryStore();
  const { url } = await issueLinkToken(store, MEMBER, BOT);
  assert.equal((await linkTelegramChat(store, startOf(url), 4242)).outcome, "linked");
  assert.equal((await linkTelegramChat(store, startOf(url), ATTACKER_CHAT)).outcome, "invalid");
  assert.equal((await linkTelegramChat(store, startOf(url), 4242)).outcome, "invalid");
  assert.equal(notifications.get(MEMBER)!.telegram_chat_id, "4242");
});

test("a new link replaces the account's unused one; old rows are cleaned up", async () => {
  const { store, tokens } = memoryStore();
  const now = new Date("2026-12-14T10:00:00Z");
  const first = await issueLinkToken(store, MEMBER, BOT, now);
  const second = await issueLinkToken(store, MEMBER, BOT, now);
  assert.equal((await linkTelegramChat(store, startOf(first.url), 4242, now)).outcome, "invalid");
  assert.equal((await linkTelegramChat(store, startOf(second.url), 4242, now)).outcome, "linked");
  // The used token stays until LINK_TOKEN_KEEP_MS after it expired, then goes.
  const muchLater = new Date(now.getTime() + LINK_TOKEN_TTL_MS + LINK_TOKEN_KEEP_MS + 1000);
  await issueLinkToken(store, ADMIN, BOT, muchLater);
  assert.deepEqual(tokens.map((r) => r.user_id), [ADMIN]);
});

test("an account without notification settings gets notFound, nobody else is linked", async () => {
  const { store, notifications } = memoryStore();
  const { url } = await issueLinkToken(store, NO_SETTINGS, BOT);
  assert.equal((await linkTelegramChat(store, startOf(url), 4242)).outcome, "notFound");
  assert.equal(notifications.get(ADMIN)!.telegram_chat_id, String(ADMIN_CHAT));
  assert.equal(notifications.get(MEMBER)!.telegram_chat_id, "");
});

test("start parameters", () => {
  assert.deepEqual(parseStartPayload("/start"), { kind: "none" });
  assert.deepEqual(parseStartPayload("/start@attendix_bot"), { kind: "none" });
  assert.deepEqual(parseStartPayload(`/start ${ADMIN}`), { kind: "invalid" });
  assert.deepEqual(parseStartPayload("/start a b"), { kind: "invalid" });
  assert.deepEqual(parseStartPayload("/startl" + "A".repeat(43)), { kind: "invalid" });
  const token = "l" + "A".repeat(43);
  assert.deepEqual(parseStartPayload(`/start ${token}`), { kind: "token", token });
  assert.ok(linkInvalidText("de").includes("„Verbinden“"));
  assert.ok(linkInvalidText("en").includes("“Connect”"));
  assert.equal(linkInvalidText("ru"), linkInvalidText("de"));
});

test("webhook: updates need the configured secret", () => {
  assert.equal(webhookAuthorized("s3cret-value", "s3cret-value"), true);
  assert.equal(webhookAuthorized("s3cret-value", "s3cret-valuX"), false);
  assert.equal(webhookAuthorized("s3cret-value", null), false);
  assert.equal(webhookAuthorized("s3cret-value", ""), false);
  // Not configured: refuse instead of accepting everything.
  assert.equal(webhookAuthorized(undefined, null), false);
  assert.equal(webhookAuthorized("", ""), false);
  assert.equal(webhookAuthorized(undefined, "anything"), false);
});

test("index.ts: the queries keep the guarantees the memory store assumes", () => {
  const source = readFileSync(new URL("./index.ts", import.meta.url), "utf8");
  const consume = source.slice(source.indexOf("async consumeToken"), source.indexOf("async setChatId"));
  assert.match(consume, /\.update\(\{ used_at: now \}\)/);
  assert.match(consume, /\.eq\('token_hash', tokenHash\)/);
  assert.match(consume, /\.is\('used_at', null\)/);
  assert.match(consume, /\.gt\('expires_at', now\)/);
  const setChat = source.slice(source.indexOf("async setChatId"), source.indexOf("async function handleLink"));
  assert.match(setChat, /\.eq\('id', userId\)/);
  // The chat is only ever stored through the token flow.
  assert.equal(source.match(/telegram_chat_id:/g)?.length, 1);
  assert.ok(!/UUID_RE/.test(source), "no userId links any more");
  assert.match(source, /webhookAuthorized\(webhookSecret, req\.headers\.get\('X-Telegram-Bot-Api-Secret-Token'\)\)/);
  // link_token needs the signed-in user (JWT), the account comes from there.
  const start = source.indexOf("async function handleLinkToken");
  const handler = source.slice(start, source.indexOf("\n}\n", start));
  assert.match(handler, /userIdFromJwt\(req\)/);
  assert.match(handler, /issueLinkToken\(linkStore, userId, BOT_USERNAME\)/);
});

test("the bot names the linked account, masked", () => {
  assert.equal(maskEmail("anna@example.org"), "an***@example.org");
  assert.equal(maskEmail("a@example.org"), "a***@example.org");
  assert.equal(maskEmail(null), null);
  assert.equal(maskEmail("no-mail"), null);
  assert.ok(linkedAccountText("de", "an***@example.org").startsWith("Konto: an***@example.org."));
  assert.ok(linkedAccountText("en", "an***@example.org").startsWith("Account: an***@example.org."));
});
