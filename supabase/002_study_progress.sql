-- AFRIQ — study progress summary. Run this in your Supabase SQL editor.
--
-- This is the ONLY study data that leaves the phone. The heavy content —
-- notebooks, sources, audio, generated decks — stays on the device. What syncs
-- here is a tiny per-day summary (a few integers), so a student's streak and
-- totals survive a reinstall or a new phone, and a linked parent can see their
-- child's progress. Kilobytes per student.

create table if not exists public.study_days (
  user_id uuid not null references public.profiles (id) on delete cascade,
  day date not null,
  cards_reviewed integer not null default 0,
  quizzes_completed integer not null default 0,
  quiz_best_percent integer,
  updated_at timestamptz not null default now(),
  primary key (user_id, day),
  constraint study_days_counts_sane check (
    cards_reviewed >= 0 and quizzes_completed >= 0
    and (quiz_best_percent is null or quiz_best_percent between 0 and 100)
  )
);

comment on table public.study_days is
  'Per-day study summary per student. The only study data synced off-device.';

alter table public.study_days enable row level security;

-- A student owns their own rows: read and write.
create policy study_days_rw_own on public.study_days
  for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- A parent may read the rows of a student they are linked to. Read only —
-- parents observe, they do not edit a child's progress.
create policy study_days_read_as_parent on public.study_days
  for select to authenticated
  using (
    exists (
      select 1 from public.parent_links pl
      where pl.parent_id = auth.uid() and pl.student_id = study_days.user_id
    )
  );

-- Admins may read all progress (for support and later analytics).
create policy study_days_read_as_admin on public.study_days
  for select to authenticated
  using (private.is_content_admin());
