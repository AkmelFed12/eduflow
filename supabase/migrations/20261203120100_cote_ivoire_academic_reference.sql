create table public.ci_school_level_catalog (
  code text primary key check (code ~ '^[A-Z0-9_]+$'),
  stage public.education_stage not null,
  cycle text not null check (
    cycle in ('primary', 'secondary_first', 'secondary_second')
  ),
  track text not null default 'general' check (
    track in ('general', 'technical')
  ),
  grade_code text not null,
  grade_label text not null,
  series_code text,
  series_label text,
  label text not null,
  sort_order smallint not null check (sort_order between 0 and 1000),
  source_url text not null,
  check (
    (cycle = 'primary' and stage = 'primary' and series_code is null)
    or (cycle <> 'primary' and stage = 'secondary')
  )
);

create table public.ci_subject_catalog (
  code text primary key check (code ~ '^[A-Z0-9_]+$'),
  name text not null unique,
  applicable_cycles text[] not null check (
    cardinality(applicable_cycles) > 0
    and applicable_cycles <@ array[
      'primary',
      'secondary_first',
      'secondary_second'
    ]::text[]
  ),
  counts_for_average boolean not null default true,
  sort_order smallint not null check (sort_order between 0 and 1000),
  source_url text not null
);

insert into public.ci_school_level_catalog (
  code, stage, cycle, grade_code, grade_label, label, sort_order, source_url
)
values
  ('CP1', 'primary', 'primary', 'CP1', 'Cours préparatoire 1', 'CP1', 10,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('CP2', 'primary', 'primary', 'CP2', 'Cours préparatoire 2', 'CP2', 20,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('CE1', 'primary', 'primary', 'CE1', 'Cours élémentaire 1', 'CE1', 30,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('CE2', 'primary', 'primary', 'CE2', 'Cours élémentaire 2', 'CE2', 40,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('CM1', 'primary', 'primary', 'CM1', 'Cours moyen 1', 'CM1', 50,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('CM2', 'primary', 'primary', 'CM2', 'Cours moyen 2', 'CM2', 60,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('6E', 'secondary', 'secondary_first', '6E', 'Sixième', '6e', 110,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('5E', 'secondary', 'secondary_first', '5E', 'Cinquième', '5e', 120,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('4E', 'secondary', 'secondary_first', '4E', 'Quatrième', '4e', 130,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('3E', 'secondary', 'secondary_first', '3E', 'Troisième', '3e', 140,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement'),
  ('2NDE_A', 'secondary', 'secondary_second', '2NDE', 'Seconde', 'Seconde A',
    210, 'https://www.education.gouv.ci/index.php/Activite/details/49'),
  ('2NDE_C', 'secondary', 'secondary_second', '2NDE', 'Seconde', 'Seconde C',
    220, 'https://www.education.gouv.ci/index.php/Activite/details/49'),
  ('1ERE_A1', 'secondary', 'secondary_second', '1ERE', 'Première',
    'Première A1', 310,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('1ERE_A2', 'secondary', 'secondary_second', '1ERE', 'Première',
    'Première A2', 320,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('1ERE_C', 'secondary', 'secondary_second', '1ERE', 'Première',
    'Première C', 330,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('1ERE_D', 'secondary', 'secondary_second', '1ERE', 'Première',
    'Première D', 340,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('TERM_A1', 'secondary', 'secondary_second', 'TERM', 'Terminale',
    'Terminale A1', 410,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('TERM_A2', 'secondary', 'secondary_second', 'TERM', 'Terminale',
    'Terminale A2', 420,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('TERM_C', 'secondary', 'secondary_second', 'TERM', 'Terminale',
    'Terminale C', 430,
    'https://www.education.gouv.ci/index.php/Activite/details/50'),
  ('TERM_D', 'secondary', 'secondary_second', 'TERM', 'Terminale',
    'Terminale D', 440,
    'https://www.education.gouv.ci/index.php/Activite/details/50');

insert into public.ci_subject_catalog (
  code, name, applicable_cycles, counts_for_average, sort_order, source_url
)
values
  ('FR', 'Français', array['primary', 'secondary_first', 'secondary_second'],
    true, 10, 'https://www.education.gouv.ci/assets/pdf/Reseau/Enseignement/fichier_6.pdf'),
  ('MAT', 'Mathématiques', array['primary', 'secondary_first', 'secondary_second'],
    true, 20, 'https://www.education.gouv.ci/assets/pdf/Reseau/Enseignement/fichier_6.pdf'),
  ('ANG', 'Anglais', array['primary', 'secondary_first', 'secondary_second'],
    true, 30, 'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('HG', 'Histoire-Géographie', array['secondary_first', 'secondary_second'],
    true, 40, 'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('EDHC', 'Éducation aux droits de l’homme et à la citoyenneté',
    array['primary', 'secondary_first', 'secondary_second'], true, 50,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('SVT', 'Sciences de la vie et de la terre',
    array['secondary_first', 'secondary_second'], true, 60,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('PC', 'Physique-Chimie', array['secondary_first', 'secondary_second'],
    true, 70, 'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('EPS', 'Éducation physique et sportive',
    array['primary', 'secondary_first', 'secondary_second'], true, 80,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('AP', 'Arts plastiques', array['primary', 'secondary_first', 'secondary_second'],
    true, 90, 'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('MUS', 'Éducation musicale',
    array['primary', 'secondary_first', 'secondary_second'], true, 100,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('PHI', 'Philosophie', array['secondary_second'], true, 110,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('ALL', 'Allemand', array['secondary_first', 'secondary_second'], true, 120,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('ESP', 'Espagnol', array['secondary_first', 'secondary_second'], true, 130,
    'https://www.education.gouv.ci/assets/pdf/Document/Textes/document_56.pdf'),
  ('SCI_TECH', 'Sciences et technologie', array['primary'], true, 140,
    'https://www.education.gouv.ci/index.php/Reseaux/enseignement');

alter table public.school_levels
  add column catalog_code text
    references public.ci_school_level_catalog(code) on delete restrict,
  add constraint school_levels_org_catalog_unique
    unique (organization_id, catalog_code);

alter table public.subjects
  add column catalog_code text
    references public.ci_subject_catalog(code) on delete restrict,
  add constraint subjects_org_catalog_unique
    unique (organization_id, catalog_code);

update public.school_levels as level
set catalog_code = catalog.code
from public.ci_school_level_catalog as catalog
where level.catalog_code is null
  and lower(btrim(level.name)) in (
    lower(catalog.label),
    lower(catalog.grade_label)
  )
  and level.stage = catalog.stage;

update public.subjects as subject
set catalog_code = catalog.code
from public.ci_subject_catalog as catalog
where subject.catalog_code is null
  and lower(btrim(subject.name)) = lower(catalog.name);

create function private.can_view_school_structure(target_organization_id uuid)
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
      and membership.role in (
        'director',
        'secretary',
        'academic_coordinator'
      )
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

create function private.can_manage_academic_structure(
  target_organization_id uuid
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
      and membership.role in ('director', 'academic_coordinator')
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

drop policy academic_years_select_for_managers on public.academic_years;
drop policy academic_years_insert_for_managers on public.academic_years;
drop policy academic_years_update_for_managers on public.academic_years;
create policy academic_years_select_for_managers
  on public.academic_years
  for select
  to authenticated
  using (private.can_view_school_structure(organization_id));
create policy academic_years_insert_for_managers
  on public.academic_years
  for insert
  to authenticated
  with check (private.can_manage_academic_structure(organization_id));
create policy academic_years_update_for_managers
  on public.academic_years
  for update
  to authenticated
  using (private.can_manage_academic_structure(organization_id))
  with check (private.can_manage_academic_structure(organization_id));

drop policy school_classes_select_for_managers on public.school_classes;
drop policy school_classes_insert_for_managers on public.school_classes;
drop policy school_classes_update_for_managers on public.school_classes;
create policy school_classes_select_for_managers
  on public.school_classes
  for select
  to authenticated
  using (private.can_view_school_structure(organization_id));
create policy school_classes_update_for_managers
  on public.school_classes
  for update
  to authenticated
  using (private.can_manage_academic_structure(organization_id))
  with check (private.can_manage_academic_structure(organization_id));

drop policy school_levels_select on public.school_levels;
drop policy school_levels_insert on public.school_levels;
drop policy school_levels_update on public.school_levels;
create policy school_levels_select
  on public.school_levels
  for select
  to authenticated
  using (private.can_view_school_structure(organization_id));

drop policy academic_terms_select on public.academic_terms;
drop policy academic_terms_insert on public.academic_terms;
drop policy academic_terms_update on public.academic_terms;
create policy academic_terms_select
  on public.academic_terms
  for select
  to authenticated
  using (private.can_view_school_structure(organization_id));
create policy academic_terms_insert
  on public.academic_terms
  for insert
  to authenticated
  with check (private.can_manage_academic_structure(organization_id));
create policy academic_terms_update
  on public.academic_terms
  for update
  to authenticated
  using (private.can_manage_academic_structure(organization_id))
  with check (private.can_manage_academic_structure(organization_id));

drop policy subjects_select on public.subjects;
drop policy subjects_insert on public.subjects;
drop policy subjects_update on public.subjects;
create policy subjects_select
  on public.subjects
  for select
  to authenticated
  using (private.can_view_school_structure(organization_id));

drop policy class_subjects_select on public.class_subjects;
drop policy class_subjects_insert on public.class_subjects;
drop policy class_subjects_update on public.class_subjects;
create policy class_subjects_select
  on public.class_subjects
  for select
  to authenticated
  using (private.can_view_school_structure(organization_id));

alter table public.ci_school_level_catalog enable row level security;
alter table public.ci_subject_catalog enable row level security;
create policy ci_school_level_catalog_select
  on public.ci_school_level_catalog
  for select
  to authenticated
  using (true);
create policy ci_subject_catalog_select
  on public.ci_subject_catalog
  for select
  to authenticated
  using (true);

revoke all on table
  public.ci_school_level_catalog,
  public.ci_subject_catalog
from public, anon, authenticated;
grant select on table
  public.ci_school_level_catalog,
  public.ci_subject_catalog
to authenticated;

revoke insert, update on table
  public.school_classes,
  public.school_levels,
  public.subjects,
  public.class_subjects
from authenticated;
grant select on table
  public.school_classes,
  public.school_levels,
  public.subjects,
  public.class_subjects
to authenticated;

create function public.create_school_class_from_catalog(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_level_code text,
  target_section text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  catalog_level public.ci_school_level_catalog%rowtype;
  school_level_id uuid;
  class_id uuid;
  section_name text := nullif(upper(btrim(target_section)), '');
begin
  if (select auth.uid()) is null
    or not private.can_manage_academic_structure(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage academic structure';
  end if;

  if section_name is not null and section_name !~ '^[A-Z0-9]{1,5}$' then
    raise exception using
      errcode = '22023',
      message = 'The class section is invalid';
  end if;

  select *
  into catalog_level
  from public.ci_school_level_catalog
  where code = upper(btrim(target_level_code));

  if not found or not exists (
    select 1
    from public.academic_years as academic_year
    where academic_year.organization_id = target_organization_id
      and academic_year.id = target_academic_year_id
  ) then
    raise exception using
      errcode = '22023',
      message = 'The school level or academic year is invalid';
  end if;

  insert into public.school_levels (
    organization_id,
    name,
    stage,
    sort_order,
    catalog_code
  )
  values (
    target_organization_id,
    catalog_level.label,
    catalog_level.stage,
    catalog_level.sort_order,
    catalog_level.code
  )
  on conflict (organization_id, catalog_code)
    do update set updated_at = now()
  returning id into school_level_id;

  insert into public.school_classes (
    organization_id,
    academic_year_id,
    level_id,
    name
  )
  values (
    target_organization_id,
    target_academic_year_id,
    school_level_id,
    concat_ws(' ', catalog_level.label, section_name)
  )
  returning id into class_id;

  return class_id;
end;
$$;

create function public.assign_catalog_subject_to_class(
  target_organization_id uuid,
  target_academic_year_id uuid,
  target_class_id uuid,
  target_subject_code text,
  target_coefficient numeric
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  catalog_subject public.ci_subject_catalog%rowtype;
  class_cycle text;
  school_subject_id uuid;
  assignment_id uuid;
begin
  if (select auth.uid()) is null
    or not private.can_manage_academic_structure(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage academic structure';
  end if;

  if target_coefficient is null
    or target_coefficient <= 0
    or target_coefficient > 100
  then
    raise exception using
      errcode = '23514',
      message = 'The coefficient must be greater than zero and at most 100';
  end if;

  select level_catalog.cycle
  into class_cycle
  from public.school_classes as school_class
  join public.school_levels as school_level
    on school_level.organization_id = school_class.organization_id
    and school_level.id = school_class.level_id
  join public.ci_school_level_catalog as level_catalog
    on level_catalog.code = school_level.catalog_code
  where school_class.organization_id = target_organization_id
    and school_class.academic_year_id = target_academic_year_id
    and school_class.id = target_class_id;

  select *
  into catalog_subject
  from public.ci_subject_catalog
  where code = upper(btrim(target_subject_code));

  if class_cycle is null
    or not found
    or not (class_cycle = any(catalog_subject.applicable_cycles))
  then
    raise exception using
      errcode = '22023',
      message = 'The class or subject is not available';
  end if;

  insert into public.subjects (
    organization_id,
    name,
    code,
    catalog_code
  )
  values (
    target_organization_id,
    catalog_subject.name,
    catalog_subject.code,
    catalog_subject.code
  )
  on conflict (organization_id, catalog_code)
    do update set
      name = excluded.name,
      code = excluded.code,
      updated_at = now()
  returning id into school_subject_id;

  insert into public.class_subjects (
    organization_id,
    academic_year_id,
    class_id,
    subject_id,
    coefficient
  )
  values (
    target_organization_id,
    target_academic_year_id,
    target_class_id,
    school_subject_id,
    target_coefficient
  )
  returning id into assignment_id;

  return assignment_id;
end;
$$;

create function public.update_catalog_subject_coefficient(
  target_organization_id uuid,
  target_assignment_id uuid,
  target_coefficient numeric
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
      message = 'Not authorized to manage academic structure';
  end if;

  if target_coefficient is null
    or target_coefficient <= 0
    or target_coefficient > 100
  then
    raise exception using
      errcode = '23514',
      message = 'The coefficient must be greater than zero and at most 100';
  end if;

  update public.class_subjects
  set coefficient = target_coefficient
  where organization_id = target_organization_id
    and id = target_assignment_id;

  return found;
end;
$$;

drop policy school_class_teacher_assignments_select
  on public.school_class_teacher_assignments;
create policy school_class_teacher_assignments_select
  on public.school_class_teacher_assignments
  for select
  to authenticated
  using (
    private.can_manage_academic_structure(organization_id)
    or (
      teacher_user_id = (select auth.uid())
      and private.can_access_attendance_class(
        organization_id,
        academic_year_id,
        class_id
      )
    )
  );

create or replace function public.list_assignable_school_teachers(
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
    or not private.can_manage_academic_structure(target_organization_id)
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

create or replace function public.list_school_class_teacher_assignments(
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
    or not private.can_manage_academic_structure(target_organization_id)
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

create or replace function public.assign_school_class_teacher(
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
    or not private.can_manage_academic_structure(target_organization_id)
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

create or replace function public.remove_school_class_teacher_assignment(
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
      message = 'Not authorized to manage teacher assignments';
  end if;

  delete from public.school_class_teacher_assignments as assignment
  where assignment.organization_id = target_organization_id
    and assignment.id = target_assignment_id;

  return found;
end;
$$;

create or replace function private.can_access_attendance_class(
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
        membership.role in (
          'director',
          'secretary',
          'academic_coordinator'
        )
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

revoke all on function private.can_view_school_structure(uuid)
  from public, anon;
revoke all on function private.can_manage_academic_structure(uuid)
  from public, anon;
grant execute on function private.can_view_school_structure(uuid)
  to authenticated;
grant execute on function private.can_manage_academic_structure(uuid)
  to authenticated;

revoke all on function public.create_school_class_from_catalog(
  uuid, uuid, text, text
) from public, anon;
revoke all on function public.assign_catalog_subject_to_class(
  uuid, uuid, uuid, text, numeric
) from public, anon;
revoke all on function public.update_catalog_subject_coefficient(
  uuid, uuid, numeric
) from public, anon;
revoke all on function public.list_assignable_school_teachers(uuid)
  from public, anon;
revoke all on function public.list_school_class_teacher_assignments(uuid)
  from public, anon;
revoke all on function public.assign_school_class_teacher(uuid, uuid, uuid)
  from public, anon;
revoke all on function public.remove_school_class_teacher_assignment(uuid, uuid)
  from public, anon;

grant execute on function public.create_school_class_from_catalog(
  uuid, uuid, text, text
) to authenticated;
grant execute on function public.assign_catalog_subject_to_class(
  uuid, uuid, uuid, text, numeric
) to authenticated;
grant execute on function public.update_catalog_subject_coefficient(
  uuid, uuid, numeric
) to authenticated;
grant execute on function public.list_assignable_school_teachers(uuid)
  to authenticated;
grant execute on function public.list_school_class_teacher_assignments(uuid)
  to authenticated;
grant execute on function public.assign_school_class_teacher(uuid, uuid, uuid)
  to authenticated;
grant execute on function public.remove_school_class_teacher_assignment(uuid, uuid)
  to authenticated;
