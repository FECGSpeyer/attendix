-- After the store switch (the old Ionic app no longer writes player.notes):
-- moves what the old app wrote since person_notes.sql into person_notes and
-- empties player.notes. Run once, after person_notes.sql.
--   * player.notes that is not yet a "legacy" entry with the same text
--   * Gespräche with a note (player.history type 3) that have no "talk"
--     entry within two minutes (the new app writes both at once)
-- player.history stays as it is (it is the person's Verlauf).

set local lock_timeout = '5s';

insert into public.person_notes (tenant_id, person_id, author_name, text, kind, created_at)
select p."tenantId", p.id, null, btrim(p.notes), 'legacy', now()
  from public.player p
 where length(btrim(coalesce(p.notes, ''))) > 0
   and not exists (
     select 1 from public.person_notes n
      where n.person_id = p.id and n.tenant_id = p."tenantId"
        and n.kind = 'legacy' and n.text = btrim(p.notes));

insert into public.person_notes (tenant_id, person_id, author_name, text, kind, created_at)
select p."tenantId", p.id, null, btrim(e->>'text'), 'talk', (e->>'date')::timestamptz
  from public.player p
 cross join lateral jsonb_array_elements(
         case when jsonb_typeof(to_jsonb(p.history)) = 'array' then to_jsonb(p.history) else '[]'::jsonb end
       ) e
 where e->>'type' = '3'
   and length(btrim(coalesce(e->>'text', ''))) > 0
   and e->>'date' ~ '^\d{4}-\d{2}-\d{2}'
   and not exists (
     select 1 from public.person_notes n
      where n.person_id = p.id and n.tenant_id = p."tenantId" and n.kind = 'talk'
        and abs(extract(epoch from (n.created_at - (e->>'date')::timestamptz))) < 120);

update public.player set notes = null where notes is not null;

notify pgrst, 'reload schema';
