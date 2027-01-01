begin;

alter table public.profiles
  add column birth_date date,
  add column affiliation text,
  add constraint profile_birth_date_valid
    check (birth_date is null or birth_date between date '1900-01-01' and current_date),
  add constraint profile_affiliation_valid
    check (affiliation is null or affiliation in ('student', 'lecturer', 'staff', 'visitor'));

commit;
