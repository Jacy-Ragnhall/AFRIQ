-- Super-admin controls: manage every account.
--
-- Run this in your Supabase SQL editor.
--
-- A super admin can see all users, change anyone's role, rename anyone, and
-- promote or demote admins. Every function here re-checks that the caller is a
-- super admin — a SECURITY DEFINER function is not protected by RLS, so the
-- check must be explicit inside the body, or any signed-in user could call it.

create or replace function private.is_super_admin()
returns boolean language sql stable security definer
set search_path = public, pg_temp as $$
  select coalesce(
    (select role = 'super_admin' from public.profiles where id = auth.uid()),
    false
  );
$$;

-- Lists every account with its email, for the admin console. Emails live in
-- auth.users, which is not directly readable, so this joins them for a super
-- admin only.
create or replace function public.admin_list_users()
returns table (
  id uuid,
  email text,
  role public.user_role,
  display_name text,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not private.is_super_admin() then
    raise exception 'super admin only';
  end if;

  return query
    select p.id, u.email::text, p.role, p.display_name, p.created_at
    from public.profiles p
    join auth.users u on u.id = p.id
    order by p.created_at desc;
end;
$$;

revoke all on function public.admin_list_users() from public, anon;
grant execute on function public.admin_list_users() to authenticated;

-- Sets any account's role, including granting or removing admin. Super admin
-- only. A super admin cannot demote themselves to a non-super role if they are
-- the last super admin, so the project can never be left with no owner.
create or replace function public.admin_set_user_role(
  target_user uuid,
  new_role public.user_role
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  super_count integer;
begin
  if not private.is_super_admin() then
    raise exception 'super admin only';
  end if;

  if target_user = auth.uid() and new_role <> 'super_admin' then
    select count(*) into super_count
    from public.profiles where role = 'super_admin';
    if super_count <= 1 then
      raise exception 'you are the last super admin; promote someone else first';
    end if;
  end if;

  update public.profiles
  set role = new_role, updated_at = now()
  where id = target_user;
end;
$$;

revoke all on function public.admin_set_user_role(uuid, public.user_role)
  from public, anon;
grant execute on function public.admin_set_user_role(uuid, public.user_role)
  to authenticated;

-- Renames any account. Super admin only.
create or replace function public.admin_set_display_name(
  target_user uuid,
  new_name text
)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if not private.is_super_admin() then
    raise exception 'super admin only';
  end if;

  update public.profiles
  set display_name = nullif(trim(new_name), ''), updated_at = now()
  where id = target_user;
end;
$$;

revoke all on function public.admin_set_display_name(uuid, text)
  from public, anon;
grant execute on function public.admin_set_display_name(uuid, text)
  to authenticated;
