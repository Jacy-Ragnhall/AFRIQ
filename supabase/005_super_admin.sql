-- AFRIQ — super-admin user management. Run in your Supabase SQL editor.
--
-- Lets a super admin view and edit every account. Safe to run more than once.

-- 1. Keep the email on the profile so the app can show a user list (it cannot
--    read auth.users directly). The signup trigger fills it going forward;
--    existing accounts are backfilled.
alter table public.profiles add column if not exists email text;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = public, pg_temp as $$
begin
  insert into public.profiles (id, role, display_name, email, language_code)
  values (
    new.id,
    'student',
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), null),
    new.email,
    coalesce(nullif(new.raw_user_meta_data ->> 'language_code', ''), 'en')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
revoke all on function public.handle_new_user() from public, anon, authenticated;

update public.profiles p
set email = u.email
from auth.users u
where u.id = p.id and p.email is null;

-- 2. A super admin may edit any profile (role, name). Admins can already read
--    all profiles; only a super admin may write another user's row.
drop policy if exists profiles_update_as_super_admin on public.profiles;
create policy profiles_update_as_super_admin on public.profiles
  for update to authenticated
  using (private.current_user_role() = 'super_admin')
  with check (private.current_user_role() = 'super_admin');

-- 3. Admins may read the parent-student links.
drop policy if exists parent_links_read_as_admin on public.parent_links;
create policy parent_links_read_as_admin on public.parent_links
  for select to authenticated
  using (private.is_content_admin());
