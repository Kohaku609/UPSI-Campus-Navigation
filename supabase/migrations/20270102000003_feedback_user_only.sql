begin;

drop policy if exists "Users and guests submit feedback" on public.feedback_submissions;

create policy "Guests submit feedback" on public.feedback_submissions
  for insert to anon
  with check (
    status = 'new'
    and user_id is null
    and submitted_email is null
  );

create policy "Non-admin users submit feedback" on public.feedback_submissions
  for insert to authenticated
  with check (
    status = 'new'
    and user_id is not distinct from (select auth.uid())
    and submitted_email is not distinct from (select auth.jwt() ->> 'email')
    and not (select public.is_admin())
  );

commit;
