create type public.attendance_status as enum (
  'present',
  'absent',
  'late',
  'excused'
);

alter table public.student_enrollments
  add constraint student_enrollments_attendance_class_unique
  unique (organization_id, academic_year_id, class_id, id);

create table public.school_class_teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  academic_year_id uuid not null,
  class_id uuid not null,
  teacher_user_id uuid not null,
  assigned_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (organization_id, academic_year_id, class_id)
    references public.school_classes (
      organization_id,
      academic_year_id,
      id
    ) on delete restrict,
  foreign key (organization_id, teacher_user_id)
    references public.memberships (organization_id, user_id)
    on delete cascade,
  unique (organization_id, academic_year_id, class_id, teacher_user_id)
);

create index school_class_teacher_assignments_teacher_idx
  on public.school_class_teacher_assignments (
    organization_id,
    teacher_user_id,
    class_id
  );

create table public.daily_attendance (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  academic_year_id uuid not null,
  class_id uuid not null,
  student_enrollment_id uuid not null,
  school_date date not null,
  status public.attendance_status not null,
  marked_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (organization_id, academic_year_id, class_id)
    references public.school_classes (
      organization_id,
      academic_year_id,
      id
    ) on delete restrict,
  foreign key (
    organization_id,
    academic_year_id,
    class_id,
    student_enrollment_id
  )
    references public.student_enrollments (
      organization_id,
      academic_year_id,
      class_id,
      id
    ) on delete restrict,
  unique (
    organization_id,
    academic_year_id,
    class_id,
    student_enrollment_id,
    school_date
  )
);

create index daily_attendance_class_date_idx
  on public.daily_attendance (
    organization_id,
    academic_year_id,
    class_id,
    school_date
  );

create trigger daily_attendance_set_updated_at
before update on public.daily_attendance
for each row execute function private.set_updated_at();

alter table public.school_class_teacher_assignments enable row level security;
alter table public.daily_attendance enable row level security;

create function private.can_access_attendance_class(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_class_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.school_classes as school_class
    join public.organizations as organization
      on organization.id = school_class.organization_id
    join public.memberships as membership
      on membership.organization_id = school_class.organization_id
    where school_class.organization_id = target_organization_id
      and school_class.academic_year_id = target_academic_year_id
      and school_class.id = target_class_id
      and organization.status = 'active'
      and membership.user_id = (select auth.uid())
      and membership.status = 'active'
      and (
        membership.role in ('director', 'secretary')
        or (
          membership.role = 'teacher'
          and exists (
            select 1
            from public.school_class_teacher_assignments as assignment
            where assignment.organization_id = school_class.organization_id
              and assignment.academic_year_id = school_class.academic_year_id
              and assignment.class_id = school_class.id
              and assignment.teacher_user_id = membership.user_id
          )
        )
      )
  );
$$;

create policy school_classes_select_for_attendance
  on public.school_classes
  for select
  to authenticated
  using (
    private.can_access_attendance_class(
      organization_id,
      academic_year_id,
      id
    )
  );

create policy academic_years_select_for_attendance
  on public.academic_years
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.school_classes as school_class
      where school_class.organization_id = academic_years.organization_id
        and school_class.academic_year_id = academic_years.id
        and private.can_access_attendance_class(
          school_class.organization_id,
          school_class.academic_year_id,
          school_class.id
        )
    )
  );

create policy school_class_teacher_assignments_select
  on public.school_class_teacher_assignments
  for select
  to authenticated
  using (
    private.can_manage_school_records(organization_id)
    or (
      teacher_user_id = (select auth.uid())
      and private.can_access_attendance_class(
        organization_id,
        academic_year_id,
        class_id
      )
    )
  );

create policy daily_attendance_select_for_assigned_class
  on public.daily_attendance
  for select
  to authenticated
  using (
    private.can_access_attendance_class(
      organization_id,
      academic_year_id,
      class_id
    )
  );

revoke all on table
  public.school_class_teacher_assignments,
  public.daily_attendance
from public, anon, authenticated;

grant select on table
  public.school_class_teacher_assignments,
  public.daily_attendance
to authenticated;

create function private.attendance_date_is_in_school_year(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_school_date date
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.academic_years as academic_year
    where academic_year.organization_id = target_organization_id
      and academic_year.id = target_academic_year_id
      and target_school_date between academic_year.starts_on
        and academic_year.ends_on
  );
$$;

create function public.list_assignable_school_teachers(
  target_organization_id uuid
)
returns table (
  user_id uuid,
  display_name text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage teacher assignments';
  end if;

  return query
  select membership.user_id, profile.display_name
  from public.memberships as membership
  join public.profiles as profile
    on profile.id = membership.user_id
  where membership.organization_id = target_organization_id
    and membership.role = 'teacher'
    and membership.status = 'active'
  order by profile.display_name
  limit 1000;
end;
$$;

create function public.list_school_class_teacher_assignments(
  target_organization_id uuid
)
returns table (
  assignment_id uuid,
  academic_year_id uuid,
  academic_year_name text,
  class_id uuid,
  class_name text,
  teacher_user_id uuid,
  teacher_name text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage teacher assignments';
  end if;

  return query
  select
    assignment.id,
    assignment.academic_year_id,
    academic_year.name,
    assignment.class_id,
    school_class.name,
    assignment.teacher_user_id,
    profile.display_name
  from public.school_class_teacher_assignments as assignment
  join public.academic_years as academic_year
    on academic_year.organization_id = assignment.organization_id
    and academic_year.id = assignment.academic_year_id
  join public.school_classes as school_class
    on school_class.organization_id = assignment.organization_id
    and school_class.academic_year_id = assignment.academic_year_id
    and school_class.id = assignment.class_id
  join public.profiles as profile
    on profile.id = assignment.teacher_user_id
  where assignment.organization_id = target_organization_id
  order by academic_year.starts_on desc, school_class.name, profile.display_name
  limit 1000;
end;
$$;

create function public.assign_school_class_teacher(
  target_organization_id uuid,
  target_class_id uuid,
  target_teacher_user_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_academic_year_id uuid;
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage teacher assignments';
  end if;

  select school_class.academic_year_id
  into target_academic_year_id
  from public.school_classes as school_class
  where school_class.organization_id = target_organization_id
    and school_class.id = target_class_id;

  if target_academic_year_id is null
    or not exists (
      select 1
      from public.memberships as membership
      where membership.organization_id = target_organization_id
        and membership.user_id = target_teacher_user_id
        and membership.role = 'teacher'
        and membership.status = 'active'
    )
  then
    raise exception using
      errcode = '22023',
      message = 'The class or active teacher is not valid for this organization';
  end if;

  insert into public.school_class_teacher_assignments (
    organization_id,
    academic_year_id,
    class_id,
    teacher_user_id,
    assigned_by
  )
  values (
    target_organization_id,
    target_academic_year_id,
    target_class_id,
    target_teacher_user_id,
    (select auth.uid())
  )
  on conflict (organization_id, academic_year_id, class_id, teacher_user_id)
  do nothing;

  return found;
end;
$$;

create function public.remove_school_class_teacher_assignment(
  target_organization_id uuid,
  target_assignment_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage teacher assignments';
  end if;

  delete from public.school_class_teacher_assignments as assignment
  where assignment.organization_id = target_organization_id
    and assignment.id = target_assignment_id;

  return found;
end;
$$;

create function public.list_daily_attendance_roster(
  target_organization_id uuid,
  target_class_id uuid,
  target_school_date date
)
returns table (
  enrollment_id uuid,
  student_name text,
  recorded_status public.attendance_status
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_academic_year_id uuid;
  active_student_count integer;
begin
  select school_class.academic_year_id
  into target_academic_year_id
  from public.school_classes as school_class
  where school_class.organization_id = target_organization_id
    and school_class.id = target_class_id;

  if target_academic_year_id is null
    or not private.can_access_attendance_class(
      target_organization_id,
      target_academic_year_id,
      target_class_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to access this attendance class';
  end if;

  if not private.attendance_date_is_in_school_year(
    target_organization_id,
    target_academic_year_id,
    target_school_date
  ) then
    raise exception using
      errcode = '22023',
      message = 'The attendance date must be within the school year';
  end if;

  select count(*)::integer
  into active_student_count
  from public.student_enrollments as enrollment
  where enrollment.organization_id = target_organization_id
    and enrollment.academic_year_id = target_academic_year_id
    and enrollment.class_id = target_class_id
    and enrollment.status = 'enrolled';

  if active_student_count > 1000 then
    raise exception using
      errcode = '54000',
      message = 'The attendance class exceeds the supported roster size';
  end if;

  return query
  select
    enrollment.id,
    student.full_name,
    attendance.status
  from public.student_enrollments as enrollment
  join public.students as student
    on student.organization_id = enrollment.organization_id
    and student.id = enrollment.student_id
  left join public.daily_attendance as attendance
    on attendance.organization_id = enrollment.organization_id
    and attendance.academic_year_id = enrollment.academic_year_id
    and attendance.class_id = enrollment.class_id
    and attendance.student_enrollment_id = enrollment.id
    and attendance.school_date = target_school_date
  where enrollment.organization_id = target_organization_id
    and enrollment.academic_year_id = target_academic_year_id
    and enrollment.class_id = target_class_id
    and enrollment.status = 'enrolled'
  order by student.full_name
  limit 1000;
end;
$$;

create function public.record_daily_attendance(
  target_organization_id uuid,
  target_class_id uuid,
  target_school_date date,
  target_records jsonb
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_academic_year_id uuid;
  active_student_count integer;
  record_count integer;
  unique_record_count integer;
  invalid_record_count integer;
  written_record_count integer;
begin
  select school_class.academic_year_id
  into target_academic_year_id
  from public.school_classes as school_class
  where school_class.organization_id = target_organization_id
    and school_class.id = target_class_id;

  if target_academic_year_id is null
    or not private.can_access_attendance_class(
      target_organization_id,
      target_academic_year_id,
      target_class_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to record attendance for this class';
  end if;

  if not private.attendance_date_is_in_school_year(
    target_organization_id,
    target_academic_year_id,
    target_school_date
  ) then
    raise exception using
      errcode = '22023',
      message = 'The attendance date must be within the school year';
  end if;

  if jsonb_typeof(target_records) <> 'array'
    or jsonb_array_length(target_records) > 1000
  then
    raise exception using
      errcode = '22023',
      message = 'Attendance records must be an array of at most 1000 entries';
  end if;

  begin
    select
      count(*)::integer,
      count(distinct entry.enrollment_id)::integer,
      count(*) filter (
        where entry.enrollment_id is null or entry.status is null
      )::integer
    into record_count, unique_record_count, invalid_record_count
    from jsonb_to_recordset(target_records) as entry (
      enrollment_id uuid,
      status public.attendance_status
    );
  exception
    when invalid_text_representation then
      raise exception using
        errcode = '22023',
        message = 'Attendance record has an invalid enrollment or status';
  end;

  if invalid_record_count > 0
    or record_count <> unique_record_count
  then
    raise exception using
      errcode = '22023',
      message = 'Attendance records contain invalid or duplicate entries';
  end if;

  select count(*)::integer
  into active_student_count
  from public.student_enrollments as enrollment
  where enrollment.organization_id = target_organization_id
    and enrollment.academic_year_id = target_academic_year_id
    and enrollment.class_id = target_class_id
    and enrollment.status = 'enrolled';

  if active_student_count = 0
    or active_student_count > 1000
    or record_count <> active_student_count
    or exists (
      select 1
      from jsonb_to_recordset(target_records) as entry (
        enrollment_id uuid,
        status public.attendance_status
      )
      where not exists (
        select 1
        from public.student_enrollments as enrollment
        where enrollment.id = entry.enrollment_id
          and enrollment.organization_id = target_organization_id
          and enrollment.academic_year_id = target_academic_year_id
          and enrollment.class_id = target_class_id
          and enrollment.status = 'enrolled'
      )
    )
  then
    raise exception using
      errcode = '22023',
      message = 'Attendance must include every currently enrolled student in this class';
  end if;

  insert into public.daily_attendance (
    organization_id,
    academic_year_id,
    class_id,
    student_enrollment_id,
    school_date,
    status,
    marked_by
  )
  select
    target_organization_id,
    target_academic_year_id,
    target_class_id,
    entry.enrollment_id,
    target_school_date,
    entry.status,
    (select auth.uid())
  from jsonb_to_recordset(target_records) as entry (
    enrollment_id uuid,
    status public.attendance_status
  )
  on conflict (
    organization_id,
    academic_year_id,
    class_id,
    student_enrollment_id,
    school_date
  )
  do update set
    status = excluded.status,
    marked_by = excluded.marked_by,
    updated_at = now();

  get diagnostics written_record_count = row_count;
  return written_record_count;
end;
$$;

revoke all on function private.can_access_attendance_class(uuid, uuid, uuid)
  from public, anon;
revoke all on function private.attendance_date_is_in_school_year(uuid, uuid, date)
  from public, anon;
grant execute on function private.can_access_attendance_class(uuid, uuid, uuid)
  to authenticated;

revoke all on function public.list_assignable_school_teachers(uuid)
  from public, anon, authenticated;
revoke all on function public.list_school_class_teacher_assignments(uuid)
  from public, anon, authenticated;
revoke all on function public.assign_school_class_teacher(uuid, uuid, uuid)
  from public, anon, authenticated;
revoke all on function public.remove_school_class_teacher_assignment(uuid, uuid)
  from public, anon, authenticated;
revoke all on function public.list_daily_attendance_roster(uuid, uuid, date)
  from public, anon, authenticated;
revoke all on function public.record_daily_attendance(uuid, uuid, date, jsonb)
  from public, anon, authenticated;

grant execute on function public.list_assignable_school_teachers(uuid)
  to authenticated;
grant execute on function public.list_school_class_teacher_assignments(uuid)
  to authenticated;
grant execute on function public.assign_school_class_teacher(uuid, uuid, uuid)
  to authenticated;
grant execute on function public.remove_school_class_teacher_assignment(uuid, uuid)
  to authenticated;
grant execute on function public.list_daily_attendance_roster(uuid, uuid, date)
  to authenticated;
grant execute on function public.record_daily_attendance(uuid, uuid, date, jsonb)
  to authenticated;
