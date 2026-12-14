-- Bereich „Organisation“, Teil 3 (nach org_area.sql und org_area_v2.sql):
-- Details zu einer Person: je Gruppe Stimme/Instrument, Rolle, Eintritt und
-- die Anwesenheit der letzten 12 Monate (vergangene, nicht archivierte
-- Termine, deren Termin-Art in den Durchschnitt zählt). Bei Dienst-Arten
-- zählen nur eingeteilte Termine. Keine Kontaktdaten, keine Notizen.
--
-- Einspielen: einmal komplett ausführen (idempotent).

create or replace function public.get_org_member_detail(p_org_id bigint, p_player_ids bigint[])
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_org_admin(p_org_id) then
    raise exception 'not allowed';
  end if;
  if coalesce(array_length(p_player_ids, 1), 0) > 20 then
    raise exception 'too many persons';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', p.id,
      'tenant_id', p."tenantId",
      'joined', p.joined,
      'instrument', i.name,
      'role', tu.role,
      'paused', coalesce(p.paused, false),
      'total', s.total,
      'attended', s.attended,
      'excused', s.excused,
      'absent', s.absent,
      'last_attended', s.last_attended
    ) order by p."tenantId")
    from player p
    join tenant_group_tenants tgt on tgt.tenant_id = p."tenantId" and tgt.tenant_group = p_org_id
    join tenants t on t.id = p."tenantId"
    left join instruments i on i.id = p.instrument
    left join "tenantUsers" tu on tu."userId"::text = p."appId"::text and tu."tenantId" = p."tenantId"
    left join lateral (
      select
        count(*) as total,
        count(*) filter (where pa.status in (1, 3, 5)
          or (pa.status = 2 and coalesce(t.shift_excused_as_present, false)
              and (pa.notes like '%Schichtbedingt%' or pa.notes like '%Arbeitsbedingt%'))) as attended,
        count(*) filter (where pa.status = 2) as excused,
        count(*) filter (where pa.status = 4) as absent,
        max(a.date::timestamptz) filter (where pa.status in (1, 3, 5)) as last_attended
      from person_attendances pa
      join attendance a on a.id = pa.attendance_id
      left join attendance_types at on at.id::text = a.type_id::text
      where pa.person_id = p.id
        and a."tenantId" = p."tenantId"
        and coalesce(a.archived, false) = false
        and a.date::timestamptz <= now()
        and a.date::timestamptz >= now() - interval '12 months'
        and coalesce(at.include_in_average, true)
        and (not coalesce(at.duty_mode, false) or coalesce(pa.duty_state, '') <> '')
    ) s on true
    where p.id = any(p_player_ids)
      and t.share_with_org
      and p."left" is null
      and coalesce(p.pending, false) = false
  ), '[]'::jsonb);
end;
$$;

revoke all on function public.get_org_member_detail(bigint, bigint[]) from public, anon;
grant execute on function public.get_org_member_detail(bigint, bigint[]) to authenticated;

notify pgrst, 'reload schema';

-- Rückweg:
-- drop function if exists public.get_org_member_detail(bigint, bigint[]);
