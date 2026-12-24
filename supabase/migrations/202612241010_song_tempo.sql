-- Tempo und Taktart am Werk (Metronom direkt am Werk starten).
-- Alle Spalten dürfen leer sein: ältere Apps (auch Ionic 4.19.x) lesen und
-- schreiben sie nicht und laufen unverändert weiter.

alter table public.songs add column if not exists tempo_bpm smallint;
alter table public.songs add column if not exists time_signature text;
-- Bezugsnote des Tempos, nur bei 2/2 (half/quarter) und 6/8, 9/8, 12/8
-- (dotted_quarter/eighth). Leer = Standard der Taktart.
alter table public.songs add column if not exists tempo_beat text;

alter table public.songs drop constraint if exists songs_tempo_bpm_range;
alter table public.songs add constraint songs_tempo_bpm_range
  check (tempo_bpm is null or tempo_bpm between 20 and 300);

alter table public.songs drop constraint if exists songs_time_signature_known;
alter table public.songs add constraint songs_time_signature_known
  check (time_signature is null or time_signature in
    ('2/2', '2/4', '3/4', '4/4', '5/4', '6/4', '3/8', '6/8', '7/8', '9/8', '12/8'));

alter table public.songs drop constraint if exists songs_tempo_beat_known;
alter table public.songs add constraint songs_tempo_beat_known
  check (tempo_beat is null or tempo_beat in ('half', 'quarter', 'dotted_quarter', 'eighth'));

comment on column public.songs.tempo_bpm is 'Tempo des Werks in Schlägen pro Minute (Bezugsnote siehe tempo_beat)';
comment on column public.songs.time_signature is 'Taktart des Werks, z. B. 4/4 oder 6/8';
comment on column public.songs.tempo_beat is 'Bezugsnote des Tempos: half, quarter, dotted_quarter, eighth; leer = Standard der Taktart';
