create table public.school_class_subject_teacher_assignments (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null,
  academic_year_id uuid not null,
  class_id uuid not null,
  subject_id uuid not null,
  teacher_user_id uuid not null,
  assigned_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  foreign key (
    organization_id,
    academic_year_id,
    class_id,
    subject_id
  )
    references public.class_subjects (
      organization_id,
      academic_year_id,
      class_id,
      subject_id
    ) on delete restrict,
  foreign key (organization_id, teacher_user_id)
    references public.memberships (organization_id, user_id)
    on delete cascade,
  unique (
    organization_id,
    academic_year_id,
    class_id,
    subject_id,
    teacher_user_id
  )
);

create index school_class_subject_teacher_assignments_teacher_idx
  on public.school_class_subject_teacher_assignments (
    organization_id,
    teacher_user_id,
    academic_year_id,
    class_id
  );

alter table public.school_class_subject_teacher_assignments
  enable row level security;

create policy school_class_subject_teacher_assignments_select
  on public.school_class_subject_teacher_assignments
  for select
  to authenticated
  using (
    private.can_manage_academic_structure(organization_id)
  );

revoke all on table public.school_class_subject_teacher_assignments
  from public, anon, authenticated;
grant select on table public.school_class_subject_teacher_assignments
  to authenticated;

create function private.can_view_gradebook_subject(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_class_id uuid,
  target_subject_id uuid
)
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
      and membership.status = 'active'
      and organization.status = 'active'
      and (
        membership.role in ('director', 'academic_coordinator')
        or (
          membership.role = 'teacher'
          and exists (
            select 1
            from public.school_class_subject_teacher_assignments as assignment
            where assignment.organization_id = target_organization_id
              and assignment.academic_year_id = target_academic_year_id
              and assignment.class_id = target_class_id
              and assignment.subject_id = target_subject_id
              and assignment.teacher_user_id = membership.user_id
          )
        )
      )
  );
$$;

create function private.can_manage_gradebook_subject(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_class_id uuid,
  target_subject_id uuid
)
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
      and membership.status = 'active'
      and organization.status = 'active'
      and (
        membership.role = 'academic_coordinator'
        or (
          membership.role = 'teacher'
          and exists (
            select 1
            from public.school_class_subject_teacher_assignments as assignment
            where assignment.organization_id = target_organization_id
              and assignment.academic_year_id = target_academic_year_id
              and assignment.class_id = target_class_id
              and assignment.subject_id = target_subject_id
              and assignment.teacher_user_id = membership.user_id
          )
        )
      )
  );
$$;

create function private.can_view_assessment_scores(
  target_organization_id uuid,
  target_assessment_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.school_assessments as assessment
    where assessment.organization_id = target_organization_id
      and assessment.id = target_assessment_id
      and private.can_view_gradebook_subject(
        assessment.organization_id,
        assessment.academic_year_id,
        assessment.class_id,
        assessment.subject_id
      )
  );
$$;

drop policy school_assessments_select
  on public.school_assessments;
create policy school_assessments_select
  on public.school_assessments
  for select
  to authenticated
  using (
    private.can_view_gradebook_subject(
      organization_id,
      academic_year_id,
      class_id,
      subject_id
    )
  );

drop policy school_assessment_scores_select
  on public.school_assessment_scores;
create policy school_assessment_scores_select
  on public.school_assessment_scores
  for select
  to authenticated
  using (
    private.can_view_assessment_scores(
      organization_id,
      assessment_id
    )
  );

create or replace function public.list_gradebook_contexts(
  target_organization_id uuid
)
returns table (
  academic_term_id uuid,
  term_name text,
  academic_year_id uuid,
  academic_year_name text,
  class_id uuid,
  class_name text,
  subject_id uuid,
  subject_name text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception using
      errcode = '42501',
      message = 'Authentication required to view gradebook contexts';
  end if;

  return query
  select
    term.id,
    term.name,
    academic_year.id,
    academic_year.name,
    school_class.id,
    school_class.name,
    subject.id,
    subject.name
  from public.academic_terms as term
  join public.academic_years as academic_year
    on academic_year.organization_id = term.organization_id
    and academic_year.id = term.academic_year_id
  join public.school_classes as school_class
    on school_class.organization_id = term.organization_id
    and school_class.academic_year_id = term.academic_year_id
  join public.class_subjects as class_subject
    on class_subject.organization_id = school_class.organization_id
    and class_subject.academic_year_id = school_class.academic_year_id
    and class_subject.class_id = school_class.id
  join public.subjects as subject
    on subject.organization_id = class_subject.organization_id
    and subject.id = class_subject.subject_id
  where term.organization_id = target_organization_id
    and private.can_view_gradebook_subject(
      school_class.organization_id,
      school_class.academic_year_id,
      school_class.id,
      subject.id
    )
  order by
    academic_year.starts_on desc,
    term.starts_on,
    school_class.name,
    subject.name
  limit 2000;
end;
$$;

create or replace function public.list_school_assessments(
  target_organization_id uuid
)
returns table (
  assessment_id uuid,
  academic_year_id uuid,
  academic_year_name text,
  academic_term_id uuid,
  term_name text,
  class_id uuid,
  class_name text,
  subject_id uuid,
  subject_name text,
  title text,
  assessment_date date,
  max_score numeric,
  student_count integer,
  graded_count integer
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null then
    raise exception using
      errcode = '42501',
      message = 'Authentication required to view assessments';
  end if;

  return query
  select
    assessment.id,
    assessment.academic_year_id,
    academic_year.name,
    assessment.academic_term_id,
    term.name,
    assessment.class_id,
    school_class.name,
    assessment.subject_id,
    subject.name,
    assessment.title,
    assessment.assessment_date,
    assessment.max_score,
    coalesce(roster.student_count, 0)::integer,
    coalesce(scores.graded_count, 0)::integer
  from public.school_assessments as assessment
  join public.academic_years as academic_year
    on academic_year.organization_id = assessment.organization_id
    and academic_year.id = assessment.academic_year_id
  join public.academic_terms as term
    on term.organization_id = assessment.organization_id
    and term.academic_year_id = assessment.academic_year_id
    and term.id = assessment.academic_term_id
  join public.school_classes as school_class
    on school_class.organization_id = assessment.organization_id
    and school_class.academic_year_id = assessment.academic_year_id
    and school_class.id = assessment.class_id
  join public.subjects as subject
    on subject.organization_id = assessment.organization_id
    and subject.id = assessment.subject_id
  left join lateral (
    select count(*)::integer as student_count
    from public.student_enrollments as enrollment
    left join public.school_assessment_scores as score
      on score.organization_id = assessment.organization_id
      and score.assessment_id = assessment.id
      and score.student_enrollment_id = enrollment.id
    where enrollment.organization_id = assessment.organization_id
      and enrollment.academic_year_id = assessment.academic_year_id
      and enrollment.class_id = assessment.class_id
      and (
        enrollment.status = 'enrolled'
        or score.id is not null
      )
  ) as roster on true
  left join lateral (
    select count(*)::integer as graded_count
    from public.school_assessment_scores as score
    where score.organization_id = assessment.organization_id
      and score.assessment_id = assessment.id
  ) as scores on true
  where assessment.organization_id = target_organization_id
    and private.can_view_gradebook_subject(
      assessment.organization_id,
      assessment.academic_year_id,
      assessment.class_id,
      assessment.subject_id
    )
  order by assessment.assessment_date desc, assessment.created_at desc
  limit 2000;
end;
$$;

create or replace function public.list_school_assessment_roster(
  target_organization_id uuid,
  target_assessment_id uuid
)
returns table (
  enrollment_id uuid,
  student_name text,
  score numeric
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  target_academic_year_id uuid;
  target_class_id uuid;
  target_subject_id uuid;
  roster_size integer;
begin
  select
    assessment.academic_year_id,
    assessment.class_id,
    assessment.subject_id
  into
    target_academic_year_id,
    target_class_id,
    target_subject_id
  from public.school_assessments as assessment
  where assessment.organization_id = target_organization_id
    and assessment.id = target_assessment_id;

  if target_academic_year_id is null
    or not private.can_view_gradebook_subject(
      target_organization_id,
      target_academic_year_id,
      target_class_id,
      target_subject_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to view this assessment roster';
  end if;

  select count(*)::integer
  into roster_size
  from public.student_enrollments as enrollment
  left join public.school_assessment_scores as score
    on score.organization_id = enrollment.organization_id
    and score.assessment_id = target_assessment_id
    and score.student_enrollment_id = enrollment.id
  where enrollment.organization_id = target_organization_id
    and enrollment.academic_year_id = target_academic_year_id
    and enrollment.class_id = target_class_id
    and (
      enrollment.status = 'enrolled'
      or score.id is not null
    );

  if roster_size > 1000 then
    raise exception using
      errcode = '54000',
      message = 'The assessment roster exceeds the supported size';
  end if;

  return query
  select enrollment.id, student.full_name, score.score
  from public.student_enrollments as enrollment
  join public.students as student
    on student.organization_id = enrollment.organization_id
    and student.id = enrollment.student_id
  left join public.school_assessment_scores as score
    on score.organization_id = enrollment.organization_id
    and score.assessment_id = target_assessment_id
    and score.student_enrollment_id = enrollment.id
  where enrollment.organization_id = target_organization_id
    and enrollment.academic_year_id = target_academic_year_id
    and enrollment.class_id = target_class_id
    and (
      enrollment.status = 'enrolled'
      or score.id is not null
    )
  order by student.full_name, enrollment.id
  limit 1000;
end;
$$;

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
    or not private.can_manage_gradebook_subject(
      target_organization_id,
      target_academic_year_id,
      target_class_id,
      target_subject_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to create an assessment for this subject';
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
  target_subject_id uuid;
  target_max_score numeric;
  input_count integer;
  unique_count integer;
begin
  select
    assessment.academic_year_id,
    assessment.class_id,
    assessment.subject_id,
    assessment.max_score
  into
    target_academic_year_id,
    target_class_id,
    target_subject_id,
    target_max_score
  from public.school_assessments as assessment
  where assessment.organization_id = target_organization_id
    and assessment.id = target_assessment_id;

  if target_academic_year_id is null
    or not private.can_manage_gradebook_subject(
      target_organization_id,
      target_academic_year_id,
      target_class_id,
      target_subject_id
    )
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to record scores for this subject';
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

revoke all on function private.can_view_gradebook(uuid, uuid, uuid)
  from public, anon, authenticated;
revoke all on function private.can_manage_gradebook(uuid, uuid, uuid)
  from public, anon, authenticated;
revoke all on function private.can_view_gradebook_subject(
  uuid, uuid, uuid, uuid
) from public, anon;
revoke all on function private.can_manage_gradebook_subject(
  uuid, uuid, uuid, uuid
) from public, anon;
revoke all on function private.can_view_assessment_scores(uuid, uuid)
  from public, anon;
grant execute on function private.can_view_gradebook_subject(
  uuid, uuid, uuid, uuid
) to authenticated;
grant execute on function private.can_manage_gradebook_subject(
  uuid, uuid, uuid, uuid
) to authenticated;
grant execute on function private.can_view_assessment_scores(uuid, uuid)
  to authenticated;

create function public.list_school_subject_teacher_assignments(
  target_organization_id uuid
)
returns table (
  assignment_id uuid,
  academic_year_id uuid,
  academic_year_name text,
  class_id uuid,
  class_name text,
  subject_id uuid,
  subject_name text,
  teacher_user_id uuid,
  teacher_name text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.can_manage_academic_structure(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage subject teacher assignments';
  end if;

  return query
  select
    assignment.id,
    assignment.academic_year_id,
    academic_year.name,
    assignment.class_id,
    school_class.name,
    assignment.subject_id,
    subject.name,
    assignment.teacher_user_id,
    profile.display_name
  from public.school_class_subject_teacher_assignments as assignment
  join public.academic_years as academic_year
    on academic_year.organization_id = assignment.organization_id
    and academic_year.id = assignment.academic_year_id
  join public.school_classes as school_class
    on school_class.organization_id = assignment.organization_id
    and school_class.academic_year_id = assignment.academic_year_id
    and school_class.id = assignment.class_id
  join public.subjects as subject
    on subject.organization_id = assignment.organization_id
    and subject.id = assignment.subject_id
  join public.profiles as profile
    on profile.id = assignment.teacher_user_id
  where assignment.organization_id = target_organization_id
  order by academic_year.starts_on desc, school_class.name, subject.name
  limit 1000;
end;
$$;

create function public.assign_school_subject_teacher(
  target_organization_id uuid,
  target_class_id uuid,
  target_subject_id uuid,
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
    or not private.can_manage_academic_structure(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to assign a teacher to a subject';
  end if;

  select school_class.academic_year_id
  into target_academic_year_id
  from public.school_classes as school_class
  join public.class_subjects as class_subject
    on class_subject.organization_id = school_class.organization_id
    and class_subject.academic_year_id = school_class.academic_year_id
    and class_subject.class_id = school_class.id
    and class_subject.subject_id = target_subject_id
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
      message = 'The class, subject, or teacher is not valid for this organization';
  end if;

  insert into public.school_class_subject_teacher_assignments (
    organization_id,
    academic_year_id,
    class_id,
    subject_id,
    teacher_user_id,
    assigned_by
  )
  values (
    target_organization_id,
    target_academic_year_id,
    target_class_id,
    target_subject_id,
    target_teacher_user_id,
    (select auth.uid())
  )
  on conflict (
    organization_id,
    academic_year_id,
    class_id,
    subject_id,
    teacher_user_id
  ) do nothing;

  return found;
end;
$$;

create function public.remove_school_subject_teacher_assignment(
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
    or not private.can_manage_academic_structure(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to remove a subject teacher assignment';
  end if;

  delete from public.school_class_subject_teacher_assignments as assignment
  where assignment.organization_id = target_organization_id
    and assignment.id = target_assignment_id;

  return found;
end;
$$;

revoke all on function public.list_school_subject_teacher_assignments(uuid)
  from public, anon;
revoke all on function public.assign_school_subject_teacher(
  uuid, uuid, uuid, uuid
) from public, anon;
revoke all on function public.remove_school_subject_teacher_assignment(
  uuid, uuid
) from public, anon;
grant execute on function public.list_school_subject_teacher_assignments(uuid)
  to authenticated;
grant execute on function public.assign_school_subject_teacher(
  uuid, uuid, uuid, uuid
) to authenticated;
grant execute on function public.remove_school_subject_teacher_assignment(
  uuid, uuid
) to authenticated;
