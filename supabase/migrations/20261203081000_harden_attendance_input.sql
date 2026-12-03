create or replace function public.record_daily_attendance(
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

  if jsonb_typeof(target_records) is distinct from 'array' then
    raise exception using
      errcode = '22023',
      message = 'Attendance records must be an array of at most 1000 entries';
  end if;

  if jsonb_array_length(target_records) > 1000 then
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
