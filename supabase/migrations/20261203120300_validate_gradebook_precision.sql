create or replace function public.record_school_assessment_scores(
  target_organization_id uuid,
  target_assessment_id uuid,
  target_scores jsonb
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_academic_year_id uuid;
  target_class_id uuid;
  target_max_score numeric;
  input_count integer;
  unique_count integer;
begin
  select
    assessment.academic_year_id,
    assessment.class_id,
    assessment.max_score
  into
    target_academic_year_id,
    target_class_id,
    target_max_score
  from public.school_assessments as assessment
  where assessment.organization_id = target_organization_id
    and assessment.id = target_assessment_id;

  if target_academic_year_id is null
    or not private.can_manage_gradebook(
      target_organization_id,
      target_academic_year_id,
      target_class_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to record scores for this assessment';
  end if;

  if jsonb_typeof(target_scores) is distinct from 'array' then
    raise exception using
      errcode = '22023',
      message = 'Assessment scores must be a JSON array';
  end if;

  if jsonb_array_length(target_scores) < 1
    or jsonb_array_length(target_scores) > 1000
  then
    raise exception using
      errcode = '22023',
      message = 'Assessment scores must contain between 1 and 1000 records';
  end if;

  select
    count(*)::integer,
    count(distinct input.enrollment_id)::integer
  into input_count, unique_count
  from jsonb_to_recordset(target_scores) as input(
    enrollment_id uuid,
    score numeric
  );

  if input_count <> jsonb_array_length(target_scores)
    or input_count <> unique_count
    or exists (
      select 1
      from jsonb_to_recordset(target_scores) as input(
        enrollment_id uuid,
        score numeric
      )
      where input.enrollment_id is null
        or (
          input.score is not null
          and (
            input.score < 0
            or input.score > target_max_score
            or scale(input.score) > 2
          )
        )
    )
    or exists (
      select 1
      from jsonb_to_recordset(target_scores) as input(
        enrollment_id uuid,
        score numeric
      )
      where not exists (
        select 1
        from public.student_enrollments as enrollment
        where enrollment.organization_id = target_organization_id
          and enrollment.academic_year_id = target_academic_year_id
          and enrollment.class_id = target_class_id
          and enrollment.id = input.enrollment_id
          and enrollment.status = 'enrolled'
      )
    )
  then
    raise exception using
      errcode = '22023',
      message = 'Assessment scores contain invalid students or values';
  end if;

  delete from public.school_assessment_scores as score
  using jsonb_to_recordset(target_scores) as input(
    enrollment_id uuid,
    score numeric
  )
  where score.organization_id = target_organization_id
    and score.assessment_id = target_assessment_id
    and score.student_enrollment_id = input.enrollment_id
    and input.score is null;

  insert into public.school_assessment_scores (
    organization_id,
    academic_year_id,
    class_id,
    assessment_id,
    student_enrollment_id,
    score,
    recorded_by
  )
  select
    target_organization_id,
    target_academic_year_id,
    target_class_id,
    target_assessment_id,
    input.enrollment_id,
    input.score,
    (select auth.uid())
  from jsonb_to_recordset(target_scores) as input(
    enrollment_id uuid,
    score numeric
  )
  where input.score is not null
  on conflict (organization_id, assessment_id, student_enrollment_id)
  do update set
    score = excluded.score,
    recorded_by = excluded.recorded_by,
    updated_at = now();

  return input_count;
end;
$$;
