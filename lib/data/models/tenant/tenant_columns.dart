/// The columns of `tenants` the app reads for a `Tenant` (`tenant.dart`),
/// instead of `select('*')`.
///
/// `register_id` (the registration link) is left out on purpose: after
/// `supabase/sql/register_link_schutz_stufe3.sql` accounts may not read that
/// column, and a `select('*')` would fail as a whole. Admins and
/// Verantwortliche get the link through `currentTenantRegisterIdProvider`.
///
/// Only columns of the model: a column missing in the database would make
/// PostgREST reject the whole query (42703), so add a column here only
/// together with the model field and once it exists in production, and in
/// `supabase/sql/register_link_schutz_stufe1.sh` (checks the list before
/// Stufe 1; a test keeps both equal).
const tenantColumns = 'id, created_at, shortName, longName, maintainTeachers, showHolidays, type, '
    'withExcuses, practiceStart, practiceEnd, seasonStart, parents, betaProgram, showMembersList, '
    'region, song_sharing_id, additional_fields, auto_approve_registrations, registration_fields, '
    'critical_rules, timezone, song_additional_fields, files_enabled, files_shared, files_max_bytes, '
    'show_all_attendances, show_all_attendances_info_text, absence_reasons, late_reasons, duty_view, '
    'shift_excused_as_present, ai_assistant_enabled';
