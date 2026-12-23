-- Rücknahme von notification_tenant_settings.sql. Die Einstellungen je
-- Gruppe gehen verloren, es gelten wieder die allgemeinen Schalter.
alter table public.notifications drop column if exists tenant_settings;

notify pgrst, 'reload schema';
