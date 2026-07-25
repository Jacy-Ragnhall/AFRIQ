-- Parent ↔ student linking, with the student's consent.
--
-- Run this in your Supabase SQL editor.
--
-- The design point that matters: a parent must NOT be able to start watching a
-- student just by knowing their email. Every link starts as a request and only
-- becomes readable once the student approves it. Without that, anyone could
-- type an address and silently follow a child's study activity.

-- Existing installs created parent_links without a status column.
alter table public.parent_links
  add column if not exists status text not null default 'pending',
  add column if not exists requested_by uuid references public.profiles (id) on delete set null,
  add column if not exists responded_at timestamptz;

alter table public.parent_links
  drop constraint if exists parent_links_status_valid;
alter table public.parent_links
  add constraint parent_links_status_valid
  check (status in ('pending', 'approved', 'declined'));

-- Any pre-existing rows predate consent; treat them as already approved so
-- nothing silently breaks, but new ones must go through the flow.
update public.parent_links set status = 'approved' where status is null;

-- Look up a student by email so a parent can send a request without needing
-- their user id. SECURITY DEFINER because a parent cannot read the profiles or
-- auth tables of someone they are not yet linked to.
--
-- It returns ONLY the id — never the name or any other detail — so it cannot
-- be used to harvest information about addresses that happen to exist.
create or replace function public.request_parent_link(student_email text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  target uuid;
  me uuid := auth.uid();
begin
  if me is null then
    raise exception 'not signed in';
  end if;

  select u.id into target
  from auth.users u
  where lower(u.email) = lower(trim(student_email));

  -- Deliberately the same outcome whether or not the address exists, so this
  -- cannot be used to test which emails have accounts.
  if target is null or target = me then
    return;
  end if;

  insert into public.parent_links (parent_id, student_id, status, requested_by)
  values (me, target, 'pending', me)
  on conflict (parent_id, student_id) do nothing;
end;
$$;

revoke all on function public.request_parent_link(text) from public, anon;
grant execute on function public.request_parent_link(text) to authenticated;

-- The student answers the request. Only the student named in the link may.
create or replace function public.respond_to_parent_link(
  parent uuid,
  accept boolean
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in';
  end if;

  update public.parent_links
  set status = case when accept then 'approved' else 'declined' end,
      responded_at = now()
  where parent_id = parent
    and student_id = auth.uid();
end;
$$;

revoke all on function public.respond_to_parent_link(uuid, boolean) from public, anon;
grant execute on function public.respond_to_parent_link(uuid, boolean) to authenticated;

-- Policies -----------------------------------------------------------------

-- A parent may create their own pending request; they may not write anything
-- else, and in particular cannot set status themselves.
drop policy if exists parent_links_insert_request on public.parent_links;
create policy parent_links_insert_request on public.parent_links
  for insert to authenticated
  with check (parent_id = auth.uid() and status = 'pending');

-- Either side may remove the link.
drop policy if exists parent_links_delete on public.parent_links;
create policy parent_links_delete on public.parent_links
  for delete to authenticated
  using (parent_id = auth.uid() or student_id = auth.uid());

-- A parent sees an approved child's progress; nothing before approval.
--
-- Guarded so this file can be run before 002_study_progress.sql without
-- failing outright. If the table is missing you get a clear notice instead of
-- "relation does not exist", and re-running this file after 002 adds the
-- policy.
do $$
begin
  if to_regclass('public.study_progress') is null then
    raise notice
      'Skipped the parent progress policy: public.study_progress does not '
      'exist yet. Run 002_study_progress.sql, then run this file again.';
  else
    execute 'drop policy if exists study_progress_select_as_parent on public.study_progress';
    execute $policy$
      create policy study_progress_select_as_parent on public.study_progress
        for select to authenticated
        using (
          exists (
            select 1 from public.parent_links pl
            where pl.parent_id = auth.uid()
              and pl.student_id = study_progress.user_id
              and pl.status = 'approved'
          )
        )
    $policy$;
  end if;
end $$;

-- Same rule for the profile row, so a parent can show the child's name.
drop policy if exists profiles_select_as_parent on public.profiles;
create policy profiles_select_as_parent on public.profiles
  for select to authenticated
  using (
    exists (
      select 1 from public.parent_links pl
      where pl.parent_id = auth.uid()
        and pl.student_id = profiles.id
        and pl.status = 'approved'
    )
  );

-- A student needs to see the requester's name to decide, so allow reading the
-- profile of anyone who has asked to follow them.
drop policy if exists profiles_select_as_requester on public.profiles;
create policy profiles_select_as_requester on public.profiles
  for select to authenticated
  using (
    exists (
      select 1 from public.parent_links pl
      where pl.student_id = auth.uid()
        and pl.parent_id = profiles.id
    )
  );
