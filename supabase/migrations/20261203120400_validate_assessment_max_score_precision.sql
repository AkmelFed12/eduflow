create or replace function public.create_school_assessment(
  target_organization_id uuid,
  target_academic_term_id uuid,
  target_class_id uuid,
  target_subject_id uuid,
  target_title text,
  target_assessment_date date,
  target_max_score numeric
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_academic_year_id uuid;
  assessment_id uuid := gen_random_uuid();
  normalized_title text := btrim(target_title);
begin
  select school_class.academic_year_id
  into target_academic_year_id
  from public.school_classes as school_class
  join public.class_subjects as class_subject
    on class_subject.organization_id = school_class.organization_id
    and class_subject.academic_year_id = school_class.academic_year_id
    and class_subject.class_id = school_class.id
    and class_subject.subject_id = target_subject_id
  join public.academic_terms as term
    on term.organization_id = school_class.organization_id
    and term.academic_year_id = school_class.academic_year_id
    and term.id = target_academic_term_id
  where school_class.organization_id = target_organization_id
    and school_class.id = target_class_id;

  if (select auth.uid()) is null
    or target_academic_year_id is null
    or not private.can_manage_gradebook(
      target_organization_id,
      target_academic_year_id,
      target_class_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to create an assessment for this class';
  end if;

  if normalized_title is null
    or length(normalized_title) < 1
    or length(normalized_title) > 120
    or target_assessment_date is null
    or target_max_score is null
    or target_max_score <= 0
    or target_max_score > 1000
    or scale(target_max_score) > 2
  then
    raise exception using
      errcode = '22023',
      message = 'Assessment details are not valid';
  end if;

  insert into public.school_assessments (
    id,
    organization_id,
    academic_year_id,
    class_id,
    academic_term_id,
    subject_id,
    title,
    assessment_date,
    max_score,
    created_by
  )
  values (
    assessment_id,
    target_organization_id,
    target_academic_year_id,
    target_class_id,
    target_academic_term_id,
    target_subject_id,
    normalized_title,
    target_assessment_date,
    target_max_score,
    (select auth.uid())
  );

  return assessment_id;
end;
$$;
