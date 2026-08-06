-- HS MUSIC AI — Phase 3.5
-- Run this once in Supabase Dashboard > SQL Editor.

create table if not exists public.student_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text not null default '',
  phone text not null default '',
  course text not null default 'Singing',
  branch text not null default 'Preetam Nagar',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.student_sync (
  user_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.student_profiles enable row level security;
alter table public.student_sync enable row level security;

drop policy if exists "Students read own profile" on public.student_profiles;
create policy "Students read own profile"
on public.student_profiles for select
to authenticated
using ((select auth.uid()) = id);

drop policy if exists "Students create own profile" on public.student_profiles;
create policy "Students create own profile"
on public.student_profiles for insert
to authenticated
with check ((select auth.uid()) = id);

drop policy if exists "Students update own profile" on public.student_profiles;
create policy "Students update own profile"
on public.student_profiles for update
to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

drop policy if exists "Students read own sync" on public.student_sync;
create policy "Students read own sync"
on public.student_sync for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Students create own sync" on public.student_sync;
create policy "Students create own sync"
on public.student_sync for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Students update own sync" on public.student_sync;
create policy "Students update own sync"
on public.student_sync for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

grant select, insert, update on public.student_profiles to authenticated;
grant select, insert, update on public.student_sync to authenticated;

create or replace function public.handle_new_hs_music_student()
returns trigger
language plpgsql
security definer set search_path = ''
as $$
begin
  insert into public.student_profiles (
    id,
    full_name,
    email,
    phone,
    course,
    branch
  )
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', 'HS MUSIC Artist'),
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data ->> 'phone', ''),
    coalesce(new.raw_user_meta_data ->> 'course', 'Singing'),
    coalesce(new.raw_user_meta_data ->> 'branch', 'Preetam Nagar')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_hs_music_student_created on auth.users;
create trigger on_hs_music_student_created
after insert on auth.users
for each row execute procedure public.handle_new_hs_music_student();
