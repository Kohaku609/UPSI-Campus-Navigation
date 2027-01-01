begin;

create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (length(btrim(display_name)) between 1 and 80),
  avatar_path text,
  updated_at timestamptz not null default now(),
  constraint own_avatar_path check (
    avatar_path is null or avatar_path like (user_id::text || '/%')
  )
);

alter table public.profiles enable row level security;
revoke all on public.profiles from public, anon, authenticated;
grant select, insert, update on public.profiles to authenticated;

create policy "Users read own profile" on public.profiles
  for select to authenticated using (user_id = (select auth.uid()));
create policy "Users create own profile" on public.profiles
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "Users update own profile" on public.profiles
  for update to authenticated using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'profile-avatars', 'profile-avatars', false, 2097152,
  array['image/jpeg', 'image/png', 'image/webp']
);

create policy "Users read own avatars" on storage.objects
  for select to authenticated using (
    bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "Users upload own avatars" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );
create policy "Users delete own avatars" on storage.objects
  for delete to authenticated using (
    bucket_id = 'profile-avatars' and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Signed-in users can follow their own submissions and review status.
create policy "Users read own feedback" on public.feedback_submissions
  for select to authenticated using (user_id = (select auth.uid()));
create index feedback_submissions_user_created_idx
  on public.feedback_submissions (user_id, created_at desc, id desc);

commit;
