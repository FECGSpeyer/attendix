// LINK_PREVIEW on the VPS: port of functions/register/[id].js (Cloudflare Pages
// Function). Serves shared links as the normal app page (index.html) with a
// fitting title and Open Graph tags, so WhatsApp, Telegram, iMessage … show
// more than just "Attendix":
// - /register/<id>: "Einladung zu <Gruppe>"
// - /<song_sharing_id>/<songId> (Werk link): "<Werk> · <Komponist>",
//   "Noten und Stimmen von <Gruppe> …"
// - /<song_sharing_id> (public Werke list): "Werke von <Gruppe>"
// nginx sends only these paths here, adds the security headers and falls
// back to the plain index.html when this service is down.
//
// Reads SUPABASE_URL and SUPABASE_ANON_KEY from the deployed assets/.env.app,
// so it needs no own settings. No dependencies (Node >= 20).
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';

const WEB_ROOT = process.env.WEB_ROOT || '/web';
const LOOKUP_TTL_MS = 10 * 60 * 1000;
const cache = new Map(); // id -> { name, at }

async function appEnv() {
  const env = {};
  const text = await readFile(`${WEB_ROOT}/assets/.env.app`, 'utf8');
  for (const line of text.split(/\r?\n/)) {
    const m = /^\s*([A-Z_][A-Z0-9_]*)\s*=\s*(.*?)\s*$/.exec(line);
    if (m) env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
  return env;
}

const UUID = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;

// Remembers results (also "nothing found", so a wrong id does not hit
// Supabase each time) for LOOKUP_TTL_MS.
async function cached(key, load) {
  const hit = cache.get(key);
  if (hit && Date.now() - hit.at < LOOKUP_TTL_MS) return hit.value;
  const value = await load();
  if (cache.size > 5000) cache.clear();
  cache.set(key, { value, at: Date.now() });
  return value;
}

// Reads the first row the way the app does without sign-in (public anon
// key). Throws when Supabase does not answer, so that is not remembered.
async function rest(path) {
  const env = await appEnv();
  if (!env.SUPABASE_URL || !env.SUPABASE_ANON_KEY) throw new Error('no Supabase settings');
  const res = await fetch(`${env.SUPABASE_URL.replace(/\/+$/, '')}/rest/v1/${path}`, {
    headers: {
      apikey: env.SUPABASE_ANON_KEY,
      Authorization: `Bearer ${env.SUPABASE_ANON_KEY}`,
      Accept: 'application/json',
    },
    signal: AbortSignal.timeout(3000),
  });
  if (!res.ok) throw new Error(`Supabase ${res.status}`);
  const rows = await res.json();
  return Array.isArray(rows) ? rows[0] || null : null;
}

// Calls a public function (supabase/sql/public_song_sharing.sql) the way the
// app does without sign-in. Null when the function is not installed yet,
// then the caller reads the same columns directly.
async function rpc(name, params) {
  const env = await appEnv();
  if (!env.SUPABASE_URL || !env.SUPABASE_ANON_KEY) throw new Error('no Supabase settings');
  const res = await fetch(`${env.SUPABASE_URL.replace(/\/+$/, '')}/rest/v1/rpc/${name}`, {
    method: 'POST',
    headers: {
      apikey: env.SUPABASE_ANON_KEY,
      Authorization: `Bearer ${env.SUPABASE_ANON_KEY}`,
      Accept: 'application/json',
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(params),
    signal: AbortSignal.timeout(3000),
  });
  if (res.status === 404) return { missing: true };
  if (!res.ok) throw new Error(`Supabase ${res.status}`);
  return { value: await res.json() };
}

function firstRow(value) {
  if (Array.isArray(value)) return value[0] || null;
  return value && typeof value === 'object' ? value : null;
}

function tenantName(row) {
  return row ? (String(row.longName || '').trim() || String(row.shortName || '').trim()) : '';
}

async function groupName(id) {
  // Register ids are UUIDs; anything else is not looked up.
  if (!/^[A-Za-z0-9-]{20,64}$/.test(id)) return null;
  return (await cached(`register:${id}`, async () => {
    const viaRpc = await rpc('public_register_tenant', { p_register_id: id });
    return tenantName(viaRpc.missing
      ? await rest(`tenants?select=shortName,longName&register_id=eq.${encodeURIComponent(id)}&limit=1`)
      : firstRow(viaRpc.value));
  })) || null;
}

// Like the public Werke pages (PublicSongRepository): the tenant from its
// song_sharing_id, the Werk only within that tenant.
async function werkPreview(sharingId, songId) {
  if (!UUID.test(sharingId) || (songId != null && !/^\d{1,12}$/.test(songId))) return null;
  return cached(`werk:${sharingId}/${songId ?? ''}`, async () => {
    const tenantRpc = await rpc('public_song_share_tenant', { p_sharing_id: sharingId });
    const tenant = tenantRpc.missing
      ? await rest(`tenants?select=id,shortName,longName&song_sharing_id=eq.${encodeURIComponent(sharingId)}&limit=1`)
      : firstRow(tenantRpc.value);
    const group = tenantName(tenant);
    if (!tenant || !group) return null;
    if (songId == null) {
      return {
        title: `Werke von ${group}`,
        description: `Alle Werke von ${group} mit Noten und Stimmen. Ohne Anmeldung ansehen.`,
      };
    }
    const songRpc = await rpc('public_song_share_songs', { p_sharing_id: sharingId, p_werk_id: Number(songId) });
    const song = songRpc.missing
      ? await rest(`songs?select=name,composer&id=eq.${songId}&tenantId=eq.${encodeURIComponent(tenant.id)}&limit=1`)
      : firstRow(songRpc.value);
    // Like the public page: a Werk outside the public link has no preview.
    const name = song?.collection_public === false ? '' : String(song?.name || '').trim();
    if (!name) return null;
    const composer = String(song.composer || '').trim();
    return {
      title: composer ? `${name} · ${composer}` : name,
      description: `Noten und Stimmen von ${group}. Ohne Anmeldung ansehen.`,
    };
  });
}

function invitePreview(group) {
  return {
    title: `Einladung zu ${group}`,
    description: `Du bist zu ${group} in Attendix eingeladen. Hier meldest du dich an – ` +
      'im Browser oder in der App.',
  };
}

// The preview for a request path, or null for the plain app page.
async function previewFor(path) {
  const register = /^\/register\/([^/?#]+)/.exec(path);
  if (register) {
    const group = await groupName(decodeURIComponent(register[1]));
    return group ? invitePreview(group) : null;
  }
  const werk = /^\/([0-9a-fA-F-]{36})(?:\/(\d+))?\/?(?:[?#]|$)/.exec(path);
  if (werk) return werkPreview(werk[1], werk[2] ?? null);
  return null;
}

function escapeHtml(s) {
  return s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}

export function withPreview(html, { title, description }) {
  const t = escapeHtml(title);
  const d = escapeHtml(description);
  const setContent = (tag, value) => tag.replace(/content="[^"]*"/, `content="${value}"`);
  return html
    .replace(/<meta (?:property="og:title"|name="twitter:title")[^>]*>/g, (tag) => setContent(tag, t))
    .replace(/<meta (?:property="og:description"|name="twitter:description"|name="description")[^>]*>/g,
      (tag) => setContent(tag, d))
    .replace(/<title>[^<]*<\/title>/, `<title>${t} · Attendix</title>`);
}

createServer(async (req, res) => {
  try {
    const html = await readFile(`${WEB_ROOT}/index.html`, 'utf8');
    let out = html;
    let preview = null;
    try {
      preview = await previewFor(req.url || '');
    } catch {
      preview = null;
    }
    if (preview) out = withPreview(html, preview);
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
    res.end(req.method === 'HEAD' ? undefined : out);
  } catch (e) {
    console.error('link-preview:', e);
    res.writeHead(502);
    res.end();
  }
}).listen(8080, () => console.log('link-preview listening on 8080'));
