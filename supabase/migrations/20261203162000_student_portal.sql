create table public.student_account_links (
  organization_id uuid not null,
  student_id uuid not null,
  user_id uuid not null,
  linked_by uuid references public.profiles (id) on delete set null,
  linked_at timestamptz not null default now(),
  primary key (organization_id, student_id),
  unique (organization_id, user_id),
  foreign key (organization_id, student_id)
    references public.students (organization_id, id) on delete restrict,
  foreign key (organization_id, user_id)
    references public.memberships (organization_id, user_id) on delete cascade
);

alter table public.student_account_links enable row level security;

create function private.is_linked_student(
  target_organization_id uuid,
  target_student_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.student_account_links as link
    join public.memberships as membership
      on membership.organization_id = link.organization_id
      and membership.user_id = link.user_id
    join public.organizations as organization
      on organization.id = link.organization_id
    where link.organization_id = target_organization_id
      and link.student_id = target_student_id
      and link.user_id = (select auth.uid())
      and membership.role = 'student'
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

create policy student_account_links_select_self_or_managers
  on public.student_account_links
  for select
  to authenticated
  using (
    private.can_manage_school_records(organization_id)
    or private.is_linked_student(organization_id, student_id)
  );

revoke all on table public.student_account_links
from public, anon, authenticated;
grant select on table public.student_account_links to authenticated;

create function public.list_unlinked_student_accounts(
  target_organization_id uuid
)
returns table (
  user_id uuid,
  display_name text,
  email text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.can_manage_school_records(target_organization_id) then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage student portal links';
  end if;

  return query
  select membership.user_id, profile.display_name, auth_user.email::text
  from public.memberships as membership
  join public.profiles as profile
    on profile.id = membership.user_id
  join auth.users as auth_user
    on auth_user.id = membership.user_id
  where membership.organization_id = target_organization_id
    and membership.role = 'student'
    and membership.status = 'active'
    and auth_user.email is not null
    and auth_user.email_confirmed_at is not null
    and not exists (
      select 1
      from public.student_account_links as link
      where link.organization_id = membership.organization_id
        and link.user_id = membership.user_id
    )
  order by profile.display_name, auth_user.email
  limit 1000;
end;
$$;

create function public.link_student_account(
  target_organization_id uuid,
  target_student_id uuid,
  target_user_id uuid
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
      message = 'Not authorized to manage student portal links';
  end if;

  if not exists (
    select 1
    from public.students as student
    where student.organization_id = target_organization_id
      and student.id = target_student_id
  ) or not exists (
    select 1
    from public.memberships as membership
    join public.organizations as organization
      on organization.id = membership.organization_id
    where membership.organization_id = target_organization_id
      and membership.user_id = target_user_id
      and membership.role = 'student'
      and membership.status = 'active'
      and organization.status = 'active'
      and exists (
        select 1
        from auth.users as auth_user
        where auth_user.id = membership.user_id
          and auth_user.email_confirmed_at is not null
      )
  ) then
    raise exception using
      errcode = '22023',
      message = 'Student record or active student account is invalid';
  end if;

  insert into public.student_account_links (
    organization_id,
    student_id,
    user_id,
    linked_by
  )
  values (
    target_organization_id,
    target_student_id,
    target_user_id,
    (select auth.uid())
  );

  return true;
end;
$$;

create function private.can_view_student_subject(
  target_organization_id uuid,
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
    from public.class_subjects as class_subject
    join public.student_enrollments as enrollment
      on enrollment.organization_id = class_subject.organization_id
      and enrollment.academic_year_id = class_subject.academic_year_id
      and enrollment.class_id = class_subject.class_id
    where class_subject.organization_id = target_organization_id
      and class_subject.subject_id = target_subject_id
      and private.is_linked_student(
        enrollment.organization_id,
        enrollment.student_id
      )
  );
$$;

revoke all on function private.is_linked_student(uuid, uuid)
from public, anon;
revoke all on function private.can_view_student_subject(uuid, uuid)
from public, anon;
grant execute on function private.is_linked_student(uuid, uuid)
to authenticated;
grant execute on function private.can_view_student_subject(uuid, uuid)
to authenticated;
revoke all on function public.list_unlinked_student_accounts(uuid)
from public, anon;
revoke all on function public.link_student_account(uuid, uuid, uuid)
from public, anon;
grant execute on function public.list_unlinked_student_accounts(uuid)
to authenticated;
grant execute on function public.link_student_account(uuid, uuid, uuid)
to authenticated;

create policy students_select_for_linked_student
  on public.students
  for select
  to authenticated
  using (private.is_linked_student(organization_id, id));

create policy student_enrollments_select_for_linked_student
  on public.student_enrollments
  for select
  to authenticated
  using (private.is_linked_student(organization_id, student_id));

create policy academic_years_select_for_linked_student
  on public.academic_years
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.student_enrollments as enrollment
      where enrollment.organization_id = academic_years.organization_id
        and enrollment.academic_year_id = academic_years.id
        and private.is_linked_student(
          enrollment.organization_id,
          enrollment.student_id
        )
    )
  );

create policy school_classes_select_for_linked_student
  on public.school_classes
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.student_enrollments as enrollment
      where enrollment.organization_id = school_classes.organization_id
        and enrollment.academic_year_id = school_classes.academic_year_id
        and enrollment.class_id = school_classes.id
        and private.is_linked_student(
          enrollment.organization_id,
          enrollment.student_id
        )
    )
  );

create policy academic_terms_select_for_linked_student
  on public.academic_terms
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.student_enrollments as enrollment
      where enrollment.organization_id = academic_terms.organization_id
        and enrollment.academic_year_id = academic_terms.academic_year_id
        and private.is_linked_student(
          enrollment.organization_id,
          enrollment.student_id
        )
    )
  );

create policy subjects_select_for_linked_student
  on public.subjects
  for select
  to authenticated
  using (private.can_view_student_subject(organization_id, id));

create policy daily_attendance_select_for_linked_student
  on public.daily_attendance
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.student_enrollments as enrollment
      where enrollment.organization_id = daily_attendance.organization_id
        and enrollment.academic_year_id = daily_attendance.academic_year_id
        and enrollment.class_id = daily_attendance.class_id
        and enrollment.id = daily_attendance.student_enrollment_id
        and private.is_linked_student(
          enrollment.organization_id,
          enrollment.student_id
        )
    )
  );

create policy school_assessments_select_for_linked_student
  on public.school_assessments
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.student_enrollments as enrollment
      where enrollment.organization_id = school_assessments.organization_id
        and enrollment.academic_year_id = school_assessments.academic_year_id
        and enrollment.class_id = school_assessments.class_id
        and private.is_linked_student(
          enrollment.organization_id,
          enrollment.student_id
        )
    )
  );

create policy school_assessment_scores_select_for_linked_student
  on public.school_assessment_scores
  for select
  to authenticated
  using (
    exists (
      select 1
      from public.student_enrollments as enrollment
      where enrollment.organization_id =
          school_assessment_scores.organization_id
        and enrollment.academic_year_id =
          school_assessment_scores.academic_year_id
        and enrollment.class_id = school_assessment_scores.class_id
        and enrollment.id = school_assessment_scores.student_enrollment_id
        and private.is_linked_student(
          enrollment.organization_id,
          enrollment.student_id
        )
    )
  );
