-- Bereich „Organisation“, Teil 2 (nach org_area.sql einspielen):
--
-- 1. Wer eine Organisation anlegt, wird automatisch Organisationsverantwortliche
--    (Trigger auf tenant_groups). Weitere Personen tragen die
--    Organisationsverantwortlichen in der App ein.
-- 2. Organisationsverantwortliche entfernen Gruppen aus der Organisation
--    (org_remove_group). Die Gruppe selbst bleibt unverändert, sie gehört
--    danach nur zu keiner Organisation mehr. Die Organisation bleibt bestehen,
--    auch wenn keine Gruppe mehr übrig ist.
--
-- Einspielen: einmal komplett ausführen (idempotent).

create or replace function public.org_admins_add_creator()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null then
    insert into org_admins (org_id, user_id, created_by)
    values (new.id, auth.uid(), auth.uid())
    on conflict (org_id, user_id) do nothing;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_org_admins_add_creator on public.tenant_groups;
create trigger trg_org_admins_add_creator
  after insert on public.tenant_groups
  for each row execute function public.org_admins_add_creator();

-- Entfernt die Gruppe p_tenant_id aus der Organisation p_org_id.
-- Rückgabe: true, wenn die Gruppe zur Organisation gehörte.
create or replace function public.org_remove_group(p_org_id bigint, p_tenant_id bigint)
returns boolean
language plpgsql
volatile
security definer
set search_path = public
as $$
declare
  v_count int;
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  delete from tenant_group_tenants
  where tenant_group = p_org_id and tenant_id = p_tenant_id;
  get diagnostics v_count = row_count;
  return v_count > 0;
end;
$$;

revoke all on function public.org_admins_add_creator() from public, anon, authenticated;
revoke all on function public.org_remove_group(bigint, bigint) from public, anon;
grant execute on function public.org_remove_group(bigint, bigint) to authenticated;

notify pgrst, 'reload schema';

-- Rückweg:
-- drop function if exists public.org_remove_group(bigint, bigint);
-- drop trigger if exists trg_org_admins_add_creator on public.tenant_groups;
-- drop function if exists public.org_admins_add_creator();
