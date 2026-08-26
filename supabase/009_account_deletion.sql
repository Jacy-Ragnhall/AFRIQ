-- In-app account deletion.
--
-- Google Play requires that an app which lets users create an account also lets
-- them delete it from within the app. This function lets a signed-in user
-- delete their OWN account and nothing else: it removes their row from
-- auth.users, and because public.profiles.id references auth.users(id) ON
-- DELETE CASCADE (and everything else cascades from profiles), all of their
-- data goes with it in one step.
--
-- SECURITY DEFINER so it can touch auth.users, but it only ever deletes
-- auth.uid() — the caller — so one user can never delete another.

create or replace function public.delete_own_account()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'Not signed in.' using errcode = '28000';
  end if;

  delete from auth.users where id = uid;
end;
$$;

-- Only a signed-in user may call it; never anon or the public role.
revoke all on function public.delete_own_account() from public;
revoke all on function public.delete_own_account() from anon;
grant execute on function public.delete_own_account() to authenticated;
