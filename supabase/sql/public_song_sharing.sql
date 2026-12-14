-- STUFE 1: Öffentliche Werke-Links und Registrierungslinks lesen nur noch
-- über diese Funktionen (zum manuellen Einspielen im SQL-Editor).
--
-- Warum: Die öffentlichen Werke-Seiten (`/<song_sharing_id>[/<songId>]`)
-- haben bisher als anon direkt `select *` auf tenants, songs und instruments
-- gemacht. Damit kamen u. a. tenants.register_id (Einladungslink),
-- auto_approve_registrations, interne Gruppen-Einstellungen sowie
-- songs.removed_files (gelöschte Dateien mit Storage-URLs) und copied_from
-- beim Besucher an. Diese Funktionen geben nur die Spalten zurück, die die
-- öffentlichen Seiten zeigen.
--
-- Voraussetzung: song_collections_stufe1.sql (Funktion
-- public.song_collection_visible, Spalte songs.collection_id).
--
-- Additiv und mehrfach ausführbar. Ohne diese Datei fällt die App auf
-- schmale direkte Abfragen zurück (gleiche Spalten), sie funktioniert in
-- beiden Reihenfolgen. Stufe 2 (public_song_sharing_stufe2.sql) nimmt anon
-- danach die direkten Leserechte; erst einspielen, wenn die App mit diesen
-- Funktionen veröffentlicht und die Link-Vorschau (deploy/vps/web/
-- link-preview/server.mjs) neu gestartet ist.
--
-- Diese Datei ersetzt auch public.song_collection_visible (Eltern 6,
-- Bewerber 7 und Mitglieder ohne Rolle 99 sehen Sammlungen "für alle" nur
-- noch über den öffentlichen Link). Ist song_collections_stufe2.sql in
-- Produktion schon eingespielt, filtert die Policy
-- "songs_collection_visibility" auf songs mit dieser Funktion: Die Änderung
-- wirkt dann sofort für alle angemeldeten Nutzer, nicht erst nach dem
-- App-Release. Vorher prüfen, ob Stufe 2 aktiv ist:
--   select policyname, permissive, roles, cmd, qual
--   from pg_policies
--   where schemaname = 'public'
--     and tablename = 'songs'
--     and policyname = 'songs_collection_visibility';
--   select tgname from pg_trigger
--   where tgrelid = 'public.songs'::regclass
--     and tgname = 'songs_collection_same_tenant';
-- Eine Zeile mit permissive = 'RESTRICTIVE' und
-- qual = 'song_collection_visible(collection_id)' (und der Trigger) heißt:
-- Stufe 2 ist aktiv. Keine Zeile: Stufe 2 fehlt, die Funktion wirkt dann
-- nur in den Funktionen dieser Datei und von song_collections_stufe1.sql.
--
-- Rückbau:
--   drop function if exists public.public_song_share_tenant(text);
--   drop function if exists public.public_song_share_songs(text, bigint);
--   drop function if exists public.public_song_share_groups(text);
--   drop function if exists public.public_song_share_song_categories(text);
--   drop function if exists public.public_song_share_group_categories(text);
--   drop function if exists public.public_song_share_current(text, text);
--   drop function if exists public.public_register_tenant(text);
--   drop function if exists public.public_song_collection_public(bigint);
--   drop function if exists public.public_pick_keys(jsonb, text[]);

-- Only the listed keys of a row (whitelist; new columns stay private).
create or replace function public.public_pick_keys(p_row jsonb, p_keys text[])
returns jsonb
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_object_agg(e.key, e.value), '{}'::jsonb)
  from jsonb_each(p_row) e
  where e.key = any (p_keys);
$$;

revoke all on function public.public_pick_keys(jsonb, text[]) from public, anon, authenticated;

-- Whether a Werk of Sammlung [p_collection_id] belongs on the public link
-- (Repertoire, or a Sammlung visible to all with the public link on). The
-- public page shows only these, also to members signed in to the group.
create or replace function public.public_song_collection_public(p_collection_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select p_collection_id is null or exists (
    select 1 from song_collections c
    where c.id = p_collection_id and c.visibility = 'all' and c.public_link
  );
$$;

revoke all on function public.public_song_collection_public(bigint) from public, anon, authenticated;

-- The tenant of a Werke sharing id (null when none or sharing is off).
-- song_additional_fields: the public Werkliste shows these fields per Werk.
create or replace function public.public_song_share_tenant(p_sharing_id text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select public.public_pick_keys(
    to_jsonb(t),
    array['id', 'shortName', 'longName', 'type', 'song_sharing_id', 'song_additional_fields']
  )
  from tenants t
  where t.song_sharing_id is not null
    and lower(t.song_sharing_id::text) = lower(btrim(coalesce(p_sharing_id, '')))
  limit 1;
$$;

-- Werke of the shared tenant ([p_werk_id]: only that one), only those the
-- reader may see (Repertoire and Sammlungen of the public link; members of
-- the tenant see what they see in the app).
create or replace function public.public_song_share_songs(p_sharing_id text, p_werk_id bigint default null)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(
    public.public_pick_keys(
      to_jsonb(s),
      array['id', 'tenantId', 'name', 'number', 'prefix', 'composer', 'link', 'files',
            'withChoir', 'withSolo', 'withOrchestra', 'instrument_ids', 'category',
            'category_ids', 'additional_fields', 'collection_id']
    ) || jsonb_build_object('collection_public', public.public_song_collection_public(s.collection_id))
    order by s.number nulls last, s.id
  ), '[]'::jsonb)
  from songs s
  join tenants t on t.id = s."tenantId"
  where t.song_sharing_id is not null
    and lower(t.song_sharing_id::text) = lower(btrim(coalesce(p_sharing_id, '')))
    and (p_werk_id is null or s.id = p_werk_id)
    and public.song_collection_visible(s.collection_id);
$$;

-- Groups (instruments) of the shared tenant, without notes and the like.
create or replace function public.public_song_share_groups(p_sharing_id text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(
    public.public_pick_keys(to_jsonb(i), array['id', 'tenantId', 'name', 'maingroup', 'category', 'sort_order'])
    order by i.category nulls last, i.name
  ), '[]'::jsonb)
  from instruments i
  join tenants t on t.id = i."tenantId"
  where t.song_sharing_id is not null
    and lower(t.song_sharing_id::text) = lower(btrim(coalesce(p_sharing_id, '')));
$$;

create or replace function public.public_song_share_song_categories(p_sharing_id text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(
    public.public_pick_keys(to_jsonb(c), array['id', 'tenant_id', 'name', 'index'])
    order by c.index
  ), '[]'::jsonb)
  from song_categories c
  join tenants t on t.id = c.tenant_id
  where t.song_sharing_id is not null
    and lower(t.song_sharing_id::text) = lower(btrim(coalesce(p_sharing_id, '')));
$$;

create or replace function public.public_song_share_group_categories(p_sharing_id text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_agg(
    public.public_pick_keys(to_jsonb(c), array['id', 'tenant_id', 'name', 'sort_order'])
    order by c.name
  ), '[]'::jsonb)
  from group_categories c
  join tenants t on t.id = c.tenant_id
  where t.song_sharing_id is not null
    and lower(t.song_sharing_id::text) = lower(btrim(coalesce(p_sharing_id, '')));
$$;

-- "Aktuelle Werke" of the public Werkliste: the planned Werke from the day
-- [p_from_day] ('YYYY-MM-DD', at most two days back, so no old history) on,
-- with their Termin and conductor, plus the Terminarten (name, hide_name)
-- to group them. The same rows the app read before, the Werk only with its
-- public columns and only when visible.
create or replace function public.public_song_share_current(p_sharing_id text, p_from_day text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  with t as (
    select id from tenants
    where song_sharing_id is not null
      and lower(song_sharing_id::text) = lower(btrim(coalesce(p_sharing_id, '')))
    limit 1
  )
  select jsonb_build_object(
    'history', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', h.id,
        'date', h.date,
        'otherConductor', h."otherConductor",
        'person_id', h.person_id,
        'songId', h."songId",
        'attendance_id', h.attendance_id,
        'visible', h.visible,
        'person', case when p.id is null then null
                       else jsonb_build_object('firstName', p."firstName", 'lastName', p."lastName") end,
        'song', case when s.id is null then null else public.public_pick_keys(
          to_jsonb(s),
          array['id', 'tenantId', 'name', 'number', 'prefix', 'composer', 'link', 'files',
                'withChoir', 'withSolo', 'withOrchestra', 'instrument_ids', 'category',
                'category_ids', 'additional_fields', 'collection_id']
        ) || jsonb_build_object('collection_public', public.public_song_collection_public(s.collection_id)) end,
        'att', case when a.id is null then null
                    else jsonb_build_object('id', a.id, 'date', a.date, 'type_id', a.type_id, 'typeInfo', a."typeInfo") end
      ))
      from history h
      left join songs s on s.id = h."songId"
      left join player p on p.id = h.person_id
      left join attendance a on a.id = h.attendance_id
      where h."tenantId" = (select id from t)
        -- Day compare on the text form: works for date, timestamptz and text.
        and h.date::text >= greatest(coalesce(p_from_day, ''), to_char(now() - interval '2 days', 'YYYY-MM-DD'))
        and (s.id is null or public.song_collection_visible(s.collection_id))
    ), '[]'::jsonb),
    'types', coalesce((
      select jsonb_agg(jsonb_build_object('id', at.id, 'name', at.name, 'hide_name', at.hide_name))
      from attendance_types at
      where at.tenant_id = (select id from t)
    ), '[]'::jsonb)
  )
  where exists (select 1 from t);
$$;

-- The group behind a registration link (`/register/<register_id>`): what
-- the registration form shows and whether it approves by itself, nothing
-- else (whoever has the link knows the register_id already).
create or replace function public.public_register_tenant(p_register_id text)
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select public.public_pick_keys(
    to_jsonb(t),
    array['id', 'shortName', 'longName', 'type', 'additional_fields', 'registration_fields',
          'auto_approve_registrations']
  )
  from tenants t
  where t.register_id is not null
    and lower(t.register_id::text) = lower(btrim(coalesce(p_register_id, '')))
  limit 1;
$$;

revoke all on function public.public_song_share_tenant(text) from public;
revoke all on function public.public_song_share_songs(text, bigint) from public;
revoke all on function public.public_song_share_groups(text) from public;
revoke all on function public.public_song_share_song_categories(text) from public;
revoke all on function public.public_song_share_group_categories(text) from public;
revoke all on function public.public_song_share_current(text, text) from public;
revoke all on function public.public_register_tenant(text) from public;
grant execute on function public.public_song_share_tenant(text) to anon, authenticated;
grant execute on function public.public_song_share_songs(text, bigint) to anon, authenticated;
grant execute on function public.public_song_share_groups(text) to anon, authenticated;
grant execute on function public.public_song_share_song_categories(text) to anon, authenticated;
grant execute on function public.public_song_share_group_categories(text) to anon, authenticated;
grant execute on function public.public_song_share_current(text, text) to anon, authenticated;
grant execute on function public.public_register_tenant(text) to anon, authenticated;

-- Parents (6), applicants (7) and members without a role (99) see a
-- Sammlung "für alle" only when it is part of the public link (same as
-- song_collections.sql).
create or replace function public.song_collection_visible(p_collection_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public, pg_temp
as $$
  select p_collection_id is null or exists (
    select 1
    from song_collections c
    where c.id = p_collection_id
      and (
        (
          c.visibility = 'all'
          and (
            c.public_link
            or exists (
              select 1
              from "tenantUsers" tu
              join tenants t on t.id = tu."tenantId"
              where tu."userId" = auth.uid()::text
                and tu.role not in (6, 7, 99)
                and (tu."tenantId" = c.tenant_id or t.song_source_tenant_id = c.tenant_id)
            )
          )
        )
        or exists (
          select 1
          from "tenantUsers" tu
          join tenants t on t.id = tu."tenantId"
          where tu."userId" = auth.uid()::text
            and tu.role in (1, 3, 5)
            and (tu."tenantId" = c.tenant_id or t.song_source_tenant_id = c.tenant_id)
        )
        or (
          c.visibility = 'groups'
          and exists (
            select 1
            from player p
            join tenants t on t.id = p."tenantId"
            join instruments own on own.id = p.instrument
            join instruments g on g.id = any (c.group_ids)
            where p."appId" = auth.uid()
              and p."left" is null
              and not coalesce(p.pending, false)
              and (p."tenantId" = c.tenant_id or t.song_source_tenant_id = c.tenant_id)
              and lower(trim(own.name)) = lower(trim(g.name))
          )
        )
      )
  );
$$;

revoke all on function public.song_collection_visible(bigint) from public;
grant execute on function public.song_collection_visible(bigint) to anon, authenticated;
