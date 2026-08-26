-- Sign-up role choice, and who may follow a child.
--
-- Run this in your Supabase SQL editor.

-- 1. New accounts may be a student OR a parent, chosen at sign-up.
--
-- The role still comes from signup metadata and is still clamped in the
-- database: only 'student' or 'parent' is honoured, so admin and super_admin
-- can never be self-assigned by crafting a signup request. Anything else falls
-- back to student.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  requested text := lower(trim(coalesce(new.raw_user_meta_data ->> 'role', '')));
  chosen public.user_role;
begin
  chosen := case requested
    when 'parent' then 'parent'::public.user_role
    else 'student'::public.user_role
  end;

  insert into public.profiles (id, role, display_name, language_code)
  values (
    new.id,
    chosen,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), null),
    coalesce(nullif(new.raw_user_meta_data ->> 'language_code', ''), 'en')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke all on function public.handle_new_user() from public, anon, authenticated;

-- 2. Only a parent, admin or super admin may follow a child.
--
-- A plain student cannot follow anyone. This is enforced in the function
-- (which raises for a student) AND in the insert policy (belt and braces), so
-- the rule holds even if someone bypassed the RPC and inserted directly.
create or replace function public.request_parent_link(student_email text)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  target uuid;
  me uuid := auth.uid();
  my_role public.user_role;
begin
  if me is null then
    raise exception 'not signed in';
  end if;

  select role into my_role from public.profiles where id = me;
  if my_role = 'student' or my_role is null then
    raise exception 'only parents and administrators may follow a student';
  end if;

  select u.id into target
  from auth.users u
  where lower(u.email) = lower(trim(student_email));

  -- Same outcome whether or not the address exists, so this cannot be used to
  -- discover which emails have accounts.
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

-- The insert policy also refuses a student, so a direct insert cannot bypass
-- the role check above.
drop policy if exists parent_links_insert_request on public.parent_links;
create policy parent_links_insert_request on public.parent_links
  for insert to authenticated
  with check (
    parent_id = auth.uid()
    and status = 'pending'
    and private.current_user_role() <> 'student'
  );
