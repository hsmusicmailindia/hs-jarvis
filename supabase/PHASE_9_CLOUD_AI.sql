-- HS MUSIC AI — Phase 9 Cloud AI
-- Run after PHASE_3_5_SETUP.sql in Supabase Dashboard > SQL Editor.
-- The app can read subscription state. Only a trusted service role / store
-- webhook may create or change paid entitlements.

create table if not exists public.student_subscriptions (
  user_id uuid primary key references auth.users(id) on delete cascade,
  plan text not null check (plan in ('premium_monthly', 'premium_yearly')),
  status text not null check (status in ('trialing', 'active', 'expired', 'cancelled')),
  provider text not null check (provider in ('google_play', 'app_store', 'admin')),
  product_id text not null default '',
  provider_purchase_id text not null default '',
  valid_until timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.student_subscriptions enable row level security;

drop policy if exists "Students read own subscription" on public.student_subscriptions;
create policy "Students read own subscription"
on public.student_subscriptions for select
to authenticated
using ((select auth.uid()) = user_id);

grant select on public.student_subscriptions to authenticated;
revoke insert, update, delete on public.student_subscriptions from authenticated;

create index if not exists student_subscriptions_status_idx
on public.student_subscriptions (status, valid_until);
