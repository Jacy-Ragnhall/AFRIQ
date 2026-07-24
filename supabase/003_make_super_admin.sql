-- Make your own account the first super admin.
--
-- Run this in your Supabase SQL editor AFTER you have signed up in the AFRIQ
-- app with this email. The signup trigger creates your profile row as a
-- student; this promotes it. The app cannot do this itself — grant_role
-- refuses to mint an admin unless the caller is already one, so the first one
-- has to be set here with full database rights.

update public.profiles
set role = 'super_admin', updated_at = now()
where id = (select id from auth.users where email = 'raghnall447@gmail.com');

-- Verify — this should return one row showing 'super_admin'. If it is empty,
-- you have not signed up in the app yet: sign up first, then run this again.
select u.email, p.role
from public.profiles p
join auth.users u on u.id = p.id
where u.email = 'raghnall447@gmail.com';
