create type public.student_enrollment_status as enum (
  'enrolled',
  'completed',
  'withdrawn'
);

create table public.academic_years (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations (id) on delete restrict,
  name text not null check (length(btrim(name)) between 4 and 32),
  starts_on date not null,
  ends_on date not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (starts_on < ends_on),
  unique (organization_id, id),
  unique (organization_id, name)
);

create table public.school_classes (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  academic_year_id uuid not null,
  name text not null check (length(btrim(name)) between 1 and 80),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (organization_id, academic_year_id)
    references public.academic_years (organization_id, id) on delete restrict,
  unique (organization_id, academic_year_id, id),
  unique (organization_id, academic_year_id, name)
);

create table public.students (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations (id) on delete restrict,
  full_name text not null check (length(btrim(full_name)) between 1 and 160),
  school_number text check (
    school_number is null
    or length(btrim(school_number)) between 1 and 32
  ),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (organization_id, id)
);

create unique index students_organization_school_number_uidx
  on public.students (organization_id, lower(btrim(school_number)))
  where school_number is not null;

create table public.student_enrollments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  student_id uuid not null,
  academic_year_id uuid not null,
  class_id uuid not null,
  status public.student_enrollment_status not null default 'enrolled',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (organization_id, student_id)
    references public.students (organization_id, id) on delete restrict,
  foreign key (organization_id, academic_year_id, class_id)
    references public.school_classes (
      organization_id,
      academic_year_id,
      id
    ) on delete restrict,
  unique (organization_id, student_id, academic_year_id)
);

create index student_enrollments_roster_idx
  on public.student_enrollments (
    organization_id,
    academic_year_id,
    class_id,
    status
  );

create trigger academic_years_set_updated_at
before update on public.academic_years
for each row execute function private.set_updated_at();

create trigger school_classes_set_updated_at
before update on public.school_classes
for each row execute function private.set_updated_at();

create trigger students_set_updated_at
before update on public.students
for each row execute function private.set_updated_at();

create trigger student_enrollments_set_updated_at
before update on public.student_enrollments
for each row execute function private.set_updated_at();

create function private.can_manage_school_records(target_organization_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships as membership
    join public.organizations as organization
      on organization.id = membership.organization_id
    where membership.organization_id = target_organization_id
      and membership.user_id = (select auth.uid())
      and membership.role in ('director', 'secretary')
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

alter table public.academic_years enable row level security;
alter table public.school_classes enable row level security;
alter table public.students enable row level security;
alter table public.student_enrollments enable row level security;

create policy academic_years_select_for_managers
  on public.academic_years
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy academic_years_insert_for_managers
  on public.academic_years
  for insert
  to authenticated
  with check (private.can_manage_school_records(organization_id));

create policy academic_years_update_for_managers
  on public.academic_years
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

create policy school_classes_select_for_managers
  on public.school_classes
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy school_classes_insert_for_managers
  on public.school_classes
  for insert
  to authenticated
  with check (private.can_manage_school_records(organization_id));

create policy school_classes_update_for_managers
  on public.school_classes
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

create policy students_select_for_managers
  on public.students
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy students_update_for_managers
  on public.students
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

create policy student_enrollments_select_for_managers
  on public.student_enrollments
  for select
  to authenticated
  using (private.can_manage_school_records(organization_id));

create policy student_enrollments_update_for_managers
  on public.student_enrollments
  for update
  to authenticated
  using (private.can_manage_school_records(organization_id))
  with check (private.can_manage_school_records(organization_id));

revoke all on table
  public.academic_years,
  public.school_classes,
  public.students,
  public.student_enrollments
from anon, authenticated;

grant select, insert, update on table
  public.academic_years,
  public.school_classes
to authenticated;
grant select, update on table
  public.students,
  public.student_enrollments
to authenticated;

revoke all on function private.can_manage_school_records(uuid)
  from public, anon;
grant execute on function private.can_manage_school_records(uuid)
  to authenticated;

create function public.create_student_enrollment(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_class_id uuid,
  target_full_name text,
  target_school_number text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  student_id uuid := gen_random_uuid();
  normalized_name text := btrim(target_full_name);
  normalized_school_number text := nullif(btrim(target_school_number), '');
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage student records for this organization';
  end if;

  if normalized_name is null
    or length(normalized_name) not between 1 and 160
    or (
      normalized_school_number is not null
      and length(normalized_school_number) not between 1 and 32
    )
  then
    raise exception using
      errcode = '22023',
      message = 'Invalid student details';
  end if;

  if not exists (
    select 1
    from public.school_classes as school_class
    where school_class.id = target_class_id
      and school_class.organization_id = target_organization_id
      and school_class.academic_year_id = target_academic_year_id
  ) then
    raise exception using
      errcode = '22023',
      message = 'The selected class does not belong to this school year';
  end if;

  insert into public.students (
    id,
    organization_id,
    full_name,
    school_number
  )
  values (
    student_id,
    target_organization_id,
    normalized_name,
    normalized_school_number
  );

  insert into public.student_enrollments (
    organization_id,
    student_id,
    academic_year_id,
    class_id
  )
  values (
    target_organization_id,
    student_id,
    target_academic_year_id,
    target_class_id
  );

  return student_id;
end;
$$;

revoke all on function public.create_student_enrollment(
  uuid,
  uuid,
  uuid,
  text,
  text
) from public, anon, authenticated;
grant execute on function public.create_student_enrollment(
  uuid,
  uuid,
  uuid,
  text,
  text
) to authenticated;
