create type public.education_stage as enum ('primary', 'secondary');

create table public.school_levels (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations (id) on delete restrict,
  name text not null check (length(btrim(name)) between 1 and 80),
  stage public.education_stage not null,
  sort_order smallint not null default 0
    check (sort_order between 0 and 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, id)
);

create unique index school_levels_org_name_uidx
  on public.school_levels (organization_id, lower(btrim(name)));

alter table public.school_classes
  add column level_id uuid,
  add constraint school_classes_level_fk
    foreign key (organization_id, level_id)
    references public.school_levels (organization_id, id)
    on delete restrict;

create table public.academic_terms (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  academic_year_id uuid not null,
  name text not null check (length(btrim(name)) between 1 and 80),
  starts_on date not null,
  ends_on date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (starts_on < ends_on),
  foreign key (organization_id, academic_year_id)
    references public.academic_years (organization_id, id)
    on delete restrict,
  unique (organization_id, academic_year_id, id)
);

create unique index academic_terms_org_year_name_uidx
  on public.academic_terms (
    organization_id,
    academic_year_id,
    lower(btrim(name))
  );

create function private.validate_academic_term_bounds()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  year_start date;
  year_end date;
begin
  select academic_year.starts_on, academic_year.ends_on
  into year_start, year_end
  from public.academic_years as academic_year
  where academic_year.organization_id = new.organization_id
    and academic_year.id = new.academic_year_id;

  if year_start is null
    or new.starts_on < year_start
    or new.ends_on > year_end
  then
    raise exception using
      errcode = '23514',
      message = 'Academic term dates must be within its academic year';
  end if;

  return new;
end;
$$;

create trigger academic_terms_validate_bounds
before insert or update of organization_id, academic_year_id, starts_on, ends_on
on public.academic_terms
for each row execute function private.validate_academic_term_bounds();

create function private.prevent_academic_year_term_invalidation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1
    from public.academic_terms as term
    where term.organization_id = new.organization_id
      and term.academic_year_id = new.id
      and (
        term.starts_on < new.starts_on
        or term.ends_on > new.ends_on
      )
  ) then
    raise exception using
      errcode = '23514',
      message = 'Academic year dates cannot exclude an existing term';
  end if;

  return new;
end;
$$;

create trigger academic_years_preserve_term_bounds
before update of starts_on, ends_on
on public.academic_years
for each row execute function private.prevent_academic_year_term_invalidation();

create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations (id) on delete restrict,
  name text not null check (length(btrim(name)) between 1 and 100),
  code text check (
    code is null or length(btrim(code)) between 1 and 20
  ),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, id)
);

create unique index subjects_org_name_uidx
  on public.subjects (organization_id, lower(btrim(name)));

create unique index subjects_org_code_uidx
  on public.subjects (organization_id, lower(btrim(code)))
  where code is not null;

create table public.class_subjects (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  academic_year_id uuid not null,
  class_id uuid not null,
  subject_id uuid not null,
  coefficient numeric(6, 2) not null default 1
    check (coefficient > 0 and coefficient <= 100),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (organization_id, academic_year_id, class_id)
    references public.school_classes (
      organization_id,
      academic_year_id,
      id
    ) on delete restrict,
  foreign key (organization_id, subject_id)
    references public.subjects (organization_id, id)
    on delete restrict,
  unique (organization_id, academic_year_id, class_id, subject_id)
);

create index class_subjects_school_year_idx
  on public.class_subjects (
    organization_id,
    academic_year_id,
    class_id
  );

create trigger school_levels_set_updated_at
before update on public.school_levels
for each row execute function private.set_updated_at();

create trigger academic_terms_set_updated_at
before update on public.academic_terms
for each row execute function private.set_updated_at();

create trigger subjects_set_updated_at
before update on public.subjects
for each row execute function private.set_updated_at();

create trigger class_subjects_set_updated_at
before update on public.class_subjects
for each row execute function private.set_updated_at();

alter table public.school_levels enable row level security;
alter table public.academic_terms enable row level security;
alter table public.subjects enable row level security;
alter table public.class_subjects enable row level security;

create policy school_levels_select
  on public.school_levels
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy school_levels_insert
  on public.school_levels
  for insert
  to authenticated
  with check (private.can_manage_school_records(organization_id));

create policy school_levels_update
  on public.school_levels
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

create policy academic_terms_select
  on public.academic_terms
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy academic_terms_insert
  on public.academic_terms
  for insert
  to authenticated
  with check (private.can_manage_school_records(organization_id));

create policy academic_terms_update
  on public.academic_terms
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

create policy subjects_select
  on public.subjects
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy subjects_insert
  on public.subjects
  for insert
  to authenticated
  with check (private.can_manage_school_records(organization_id));

create policy subjects_update
  on public.subjects
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

create policy class_subjects_select
  on public.class_subjects
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy class_subjects_insert
  on public.class_subjects
  for insert
  to authenticated
  with check (private.can_manage_school_records(organization_id));

create policy class_subjects_update
  on public.class_subjects
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

revoke all on table
  public.school_levels,
  public.academic_terms,
  public.subjects,
  public.class_subjects
from public, anon, authenticated;

grant select, insert, update on table
  public.school_levels,
  public.academic_terms,
  public.subjects,
  public.class_subjects
to authenticated;

revoke all on function private.validate_academic_term_bounds()
  from public, anon, authenticated;
revoke all on function private.prevent_academic_year_term_invalidation()
  from public, anon, authenticated;
