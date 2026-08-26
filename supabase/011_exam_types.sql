-- Editable examination types.
--
-- Run this in your Supabase SQL editor.
--
-- Moves the examination list (GCE, ENS, ENAM…) out of the app's code and into a
-- table super admins can manage. Notebooks and papers keep storing the type's
-- `wire` in their exam_track column, so nothing about existing data changes —
-- this table just supplies the labels and the pickers.

create table if not exists public.exam_types (
  wire text primary key,
  label text not null,
  short_label text not null,
  sort_order integer not null default 100,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.exam_types enable row level security;

-- Anyone may read the list (it drives the pickers); only super admins write.
drop policy if exists exam_types_read on public.exam_types;
create policy exam_types_read on public.exam_types
  for select using (true);

drop policy if exists exam_types_admin_write on public.exam_types;
create policy exam_types_admin_write on public.exam_types
  for all to authenticated
  using (private.is_super_admin())
  with check (private.is_super_admin());

-- Seed the built-ins, matching the app's ExamTrack enum. Idempotent.
insert into public.exam_types (wire, label, short_label, sort_order) values
  ('gce_o', 'GCE Ordinary Level', 'GCE O/L', 0),
  ('gce_a', 'GCE Advanced Level', 'GCE A/L', 10),
  ('ens', 'ENS — École Normale Supérieure', 'ENS', 20),
  ('enam', 'ENAM — École Nationale d''Administration et de Magistrature', 'ENAM', 30),
  ('ensp', 'Polytechnique / ENSP', 'ENSP', 40),
  ('fmsb', 'Medicine — FMSB / FMBS', 'Medicine', 50),
  ('enset', 'ENSET', 'ENSET', 60),
  ('iric', 'IRIC', 'IRIC', 70),
  ('security', 'Police / Military / Customs', 'Security', 80),
  ('other', 'Other', 'Other', 90)
on conflict (wire) do nothing;
