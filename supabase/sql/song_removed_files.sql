-- "Dateien wiederherstellen": replaced and deleted files of a Werk stay
-- restorable for 30 days. The app keeps them as a JSON list (newest first)
-- next to songs.files; their storage objects stay under
-- songs/<tenant>/<song>/. Without a default value Postgres only changes the
-- table header, so this runs at once. The existing policies of songs cover
-- the new column. Until it exists the app removes files at once as before.
--
-- Back: alter table public.songs drop column if exists removed_files;

set local lock_timeout = '5s';
alter table public.songs add column if not exists removed_files jsonb;
notify pgrst, 'reload schema';
