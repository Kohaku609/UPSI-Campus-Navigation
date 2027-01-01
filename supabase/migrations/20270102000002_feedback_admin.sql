begin;

create schema if not exists upsi_private;
revoke all on schema upsi_private from public, anon, authenticated;

create table if not exists upsi_private.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);
revoke all on upsi_private.admin_users from public, anon, authenticated;

-- Check the authenticated user's UUID against a server-managed membership table.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from upsi_private.admin_users where user_id = (select auth.uid())
  );
$$;
revoke all on function public.is_admin() from public, anon, authenticated;
grant execute on function public.is_admin() to authenticated;

create table if not exists public.feedback_submissions (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('feedback', 'report')),
  subject text not null check (length(btrim(subject)) between 3 and 120),
  message text not null check (length(btrim(message)) between 10 and 2000),
  campus text not null references public.campuses(code),
  location_name text check (location_name is null or length(btrim(location_name)) between 1 and 120),
  user_id uuid default auth.uid() references auth.users(id) on delete set null,
  submitted_email text default (auth.jwt() ->> 'email'),
  status text not null default 'new' check (status in ('new','in_review','resolved')),
  created_at timestamptz not null default now()
);

create index if not exists feedback_submissions_created_idx
  on public.feedback_submissions (created_at desc, id desc);
alter table public.feedback_submissions enable row level security;

revoke all on public.feedback_submissions from public, anon, authenticated;
grant insert (kind, subject, message, campus, location_name)
  on public.feedback_submissions to anon, authenticated;
grant select on public.feedback_submissions to authenticated;
grant update (status) on public.feedback_submissions to authenticated;

drop policy if exists "Users and guests submit feedback" on public.feedback_submissions;
create policy "Users and guests submit feedback" on public.feedback_submissions
  for insert to anon, authenticated
  with check (
    status = 'new'
    and user_id is not distinct from (select auth.uid())
    and submitted_email is not distinct from (select auth.jwt() ->> 'email')
  );

drop policy if exists "Admins read feedback" on public.feedback_submissions;
create policy "Admins read feedback" on public.feedback_submissions
  for select to authenticated using ((select public.is_admin()));

drop policy if exists "Admins update feedback status" on public.feedback_submissions;
create policy "Admins update feedback status" on public.feedback_submissions
  for update to authenticated
  using ((select public.is_admin()))
  with check ((select public.is_admin()));

commit;
