-- Benachrichtigungen je Gruppe: eigene Schalter (Erinnerungen, Mitteilungen,
-- Dienste, Geburtstage, Aufgaben, Checkliste, Abmeldungen, Zusagen,
-- Registrierungen, Problemfälle) für jede Gruppe des Kontos.
--
-- Aufbau: { "<tenantId>": { "<schalter>": true|false, … }, … }
-- Ein Schalter, der für eine Gruppe nicht eingetragen ist, folgt der
-- allgemeinen Spalte gleichen Namens (birthdays, reminders, …). Ältere
-- App-Versionen lesen und schreiben weiter nur die allgemeinen Spalten.
--
-- Rückwärtskompatibel: nur eine neue Spalte mit Standardwert. Die
-- bestehenden Row-Level-Policies von notifications gelten auch für sie.
-- Rücknahme: notification_tenant_settings_rollback.sql

alter table public.notifications
  add column if not exists tenant_settings jsonb not null default '{}'::jsonb;

comment on column public.notifications.tenant_settings is
  'Schalter je Gruppe: {"<tenantId>": {"reminders": false, ...}}. Fehlender Eintrag = allgemeine Spalte.';

notify pgrst, 'reload schema';
