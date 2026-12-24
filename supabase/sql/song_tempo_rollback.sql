-- Rückweg zu supabase/migrations/202612241010_song_tempo.sql (nur von Hand).
alter table public.songs drop constraint if exists songs_tempo_bpm_range;
alter table public.songs drop constraint if exists songs_time_signature_known;
alter table public.songs drop constraint if exists songs_tempo_beat_known;
alter table public.songs drop column if exists tempo_bpm;
alter table public.songs drop column if exists time_signature;
alter table public.songs drop column if exists tempo_beat;
