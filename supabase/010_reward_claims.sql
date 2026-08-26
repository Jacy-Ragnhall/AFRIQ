-- Streak reward claims.
--
-- Run this in your Supabase SQL editor.
--
-- When a student reaches a study streak they can claim a data bundle. Claims are
-- fulfilled MANUALLY: this table records who asked, their number and network, so
-- a super admin can send the data and mark the claim sent. The streak count is
-- reported by the app and is not server-verified, so review before sending.

create table if not exists public.reward_claims (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  display_name text,
  phone text not null,
  network text not null check (network in ('mtn', 'orange')),
  streak_days integer not null,
  status text not null default 'pending'
    check (status in ('pending', 'sent', 'rejected')),
  created_at timestamptz not null default now()
);

alter table public.reward_claims enable row level security;

-- A student may create and read only their OWN claims.
drop policy if exists reward_claims_insert_own on public.reward_claims;
create policy reward_claims_insert_own on public.reward_claims
  for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists reward_claims_select_own on public.reward_claims;
create policy reward_claims_select_own on public.reward_claims
  for select to authenticated
  using (user_id = auth.uid());

-- Super admins see and manage every claim (to mark them sent). Uses the
-- SECURITY DEFINER helper from 008 so the check does not recurse through RLS.
drop policy if exists reward_claims_admin_all on public.reward_claims;
create policy reward_claims_admin_all on public.reward_claims
  for all to authenticated
  using (private.is_super_admin())
  with check (private.is_super_admin());

create index if not exists reward_claims_user_created_idx
  on public.reward_claims (user_id, created_at desc);
