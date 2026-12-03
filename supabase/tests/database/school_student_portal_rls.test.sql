begin;

select extensions.plan(32);

insert into auth.users (
  id,
  instance_id,
  aud,
  role,
  email,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data
)
values
  (
    '91000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'student-portal-director-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '91000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'student-portal-student-a1@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '91000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'student-portal-student-a2@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '91000000-0000-4000-8000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'student-portal-teacher-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '91000000-0000-4000-8000-000000000005',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'student-portal-student-b@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('91000000-0000-4000-8000-000000000001', 'Direction portail A'),
  ('91000000-0000-4000-8000-000000000002', 'Élève portail A1'),
  ('91000000-0000-4000-8000-000000000003', 'Élève portail A2'),
  ('91000000-0000-4000-8000-000000000004', 'Enseignant portail A'),
  ('91000000-0000-4000-8000-000000000005', 'Élève portail B');

insert into public.organizations (id, name, slug)
values
  (
    '92000000-0000-4000-8000-000000000001',
    'École portail A',
    'ecole-portail-a'
  ),
  (
    '92000000-0000-4000-8000-000000000002',
    'École portail B',
    'ecole-portail-b'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '92000000-0000-4000-8000-000000000001',
    '91000000-0000-4000-8000-000000000001',
    'director',
    'active'
  ),
  (
    '92000000-0000-4000-8000-000000000001',
    '91000000-0000-4000-8000-000000000002',
    'student',
    'active'
  ),
  (
    '92000000-0000-4000-8000-000000000001',
    '91000000-0000-4000-8000-000000000003',
    'student',
    'active'
  ),
  (
    '92000000-0000-4000-8000-000000000001',
    '91000000-0000-4000-8000-000000000004',
    'teacher',
    'active'
  ),
  (
    '92000000-0000-4000-8000-000000000002',
    '91000000-0000-4000-8000-000000000005',
    'student',
    'active'
  );

insert into public.academic_years (
  id,
  organization_id,
  name,
  starts_on,
  ends_on
)
values
  (
    '93000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  ),
  (
    '93000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000002',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  );

insert into public.school_classes (
  id,
  organization_id,
  academic_year_id,
  name
)
values
  (
    '94000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '6e A1'
  ),
  (
    '94000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '6e A2'
  ),
  (
    '94000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000002',
    '6e B'
  );

insert into public.students (id, organization_id, full_name, school_number)
values
  (
    '95000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    'Élève dossier A1',
    'PORTAIL-A1'
  ),
  (
    '95000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    'Élève dossier A2',
    'PORTAIL-A2'
  ),
  (
    '95000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    'Élève dossier B',
    'PORTAIL-B'
  );

insert into public.student_enrollments (
  id,
  organization_id,
  student_id,
  academic_year_id,
  class_id
)
values
  (
    'a3000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '95000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000001'
  ),
  (
    'a3000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '95000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000002'
  ),
  (
    'a3000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '95000000-0000-4000-8000-000000000003',
    '93000000-0000-4000-8000-000000000002',
    '94000000-0000-4000-8000-000000000003'
  );

insert into public.academic_terms (
  id,
  organization_id,
  academic_year_id,
  name,
  starts_on,
  ends_on
)
values
  (
    '96000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    'Trimestre A1',
    '2026-09-01',
    '2026-12-20'
  ),
  (
    '96000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    'Trimestre A2',
    '2026-09-01',
    '2026-12-20'
  ),
  (
    '96000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000002',
    'Trimestre B',
    '2026-09-01',
    '2026-12-20'
  );

insert into public.subjects (id, organization_id, name)
values
  (
    '97000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    'Mathématiques A1'
  ),
  (
    '97000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    'Français A2'
  ),
  (
    '97000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    'Mathématiques B'
  );

insert into public.class_subjects (
  id,
  organization_id,
  academic_year_id,
  class_id,
  subject_id
)
values
  (
    '98000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000001',
    '97000000-0000-4000-8000-000000000001'
  ),
  (
    '98000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000002',
    '97000000-0000-4000-8000-000000000002'
  ),
  (
    '98000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000002',
    '94000000-0000-4000-8000-000000000003',
    '97000000-0000-4000-8000-000000000003'
  );

insert into public.school_assessments (
  id,
  organization_id,
  academic_year_id,
  class_id,
  academic_term_id,
  subject_id,
  title,
  assessment_date,
  max_score
)
values
  (
    '99000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000001',
    '96000000-0000-4000-8000-000000000001',
    '97000000-0000-4000-8000-000000000001',
    'Évaluation A1',
    '2026-10-10',
    20
  ),
  (
    '99000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000002',
    '96000000-0000-4000-8000-000000000002',
    '97000000-0000-4000-8000-000000000002',
    'Évaluation A2',
    '2026-10-10',
    20
  ),
  (
    '99000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000002',
    '94000000-0000-4000-8000-000000000003',
    '96000000-0000-4000-8000-000000000003',
    '97000000-0000-4000-8000-000000000003',
    'Évaluation B',
    '2026-10-10',
    20
  );

insert into public.school_assessment_scores (
  id,
  organization_id,
  academic_year_id,
  class_id,
  assessment_id,
  student_enrollment_id,
  score
)
values
  (
    'a1000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000001',
    '99000000-0000-4000-8000-000000000001',
    'a3000000-0000-4000-8000-000000000001',
    12
  ),
  (
    'a1000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000002',
    '99000000-0000-4000-8000-000000000002',
    'a3000000-0000-4000-8000-000000000002',
    18
  ),
  (
    'a1000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000002',
    '94000000-0000-4000-8000-000000000003',
    '99000000-0000-4000-8000-000000000003',
    'a3000000-0000-4000-8000-000000000003',
    15
  );

insert into public.daily_attendance (
  id,
  organization_id,
  academic_year_id,
  class_id,
  student_enrollment_id,
  school_date,
  status
)
values
  (
    'a2000000-0000-4000-8000-000000000001',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000001',
    'a3000000-0000-4000-8000-000000000001',
    '2026-10-10',
    'present'
  ),
  (
    'a2000000-0000-4000-8000-000000000002',
    '92000000-0000-4000-8000-000000000001',
    '93000000-0000-4000-8000-000000000001',
    '94000000-0000-4000-8000-000000000002',
    'a3000000-0000-4000-8000-000000000002',
    '2026-10-10',
    'absent'
  ),
  (
    'a2000000-0000-4000-8000-000000000003',
    '92000000-0000-4000-8000-000000000002',
    '93000000-0000-4000-8000-000000000002',
    '94000000-0000-4000-8000-000000000003',
    'a3000000-0000-4000-8000-000000000003',
    '2026-10-10',
    'late'
  );

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '91000000-0000-4000-8000-000000000001';

select extensions.is(
  (
    select count(*)::integer
    from public.list_unlinked_student_accounts(
      '92000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'La direction ne voit que les comptes élèves actifs non reliés'
);
select extensions.is(
  public.link_student_account(
    '92000000-0000-4000-8000-000000000001',
    '95000000-0000-4000-8000-000000000001',
    '91000000-0000-4000-8000-000000000002'
  ),
  true,
  'La direction peut relier un compte élève actif à une fiche du même établissement'
);
select extensions.throws_ok(
  $$
    select public.link_student_account(
      '92000000-0000-4000-8000-000000000001',
      '95000000-0000-4000-8000-000000000002',
      '91000000-0000-4000-8000-000000000002'
    )
  $$,
  '23505',
  null,
  'Un compte élève ne peut pas être relié à plusieurs fiches'
);
select extensions.is(
  (select count(*)::integer from public.student_account_links),
  1,
  'La direction peut consulter le lien créé dans son établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_unlinked_student_accounts(
      '92000000-0000-4000-8000-000000000001'
    )
  ),
  1,
  'Un compte déjà relié disparaît des choix disponibles'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '91000000-0000-4000-8000-000000000002';

select extensions.is(
  (select count(*)::integer from public.student_account_links),
  1,
  'Un élève peut consulter son propre lien de portail'
);
select extensions.is(
  (
    select count(*)::integer
    from public.students
    where id = '95000000-0000-4000-8000-000000000001'
  ),
  1,
  'Un élève peut consulter sa propre fiche'
);
select extensions.is(
  (
    select count(*)::integer
    from public.students
    where id = '95000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter la fiche d’un autre élève'
);
select extensions.is(
  (
    select count(*)::integer
    from public.students
    where organization_id = '92000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter les fiches d’un autre établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.student_enrollments
    where student_id = '95000000-0000-4000-8000-000000000001'
  ),
  1,
  'Un élève peut consulter ses propres inscriptions'
);
select extensions.is(
  (
    select count(*)::integer
    from public.student_enrollments
    where student_id = '95000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter les inscriptions d’un autre élève'
);
select extensions.is(
  (select count(*)::integer from public.academic_years),
  1,
  'Un élève peut consulter son année scolaire'
);
select extensions.is(
  (
    select count(*)::integer
    from public.academic_years
    where id = '93000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter une année d’un autre établissement'
);
select extensions.is(
  (select count(*)::integer from public.school_classes),
  1,
  'Un élève peut consulter sa classe'
);
select extensions.is(
  (
    select count(*)::integer
    from public.school_classes
    where id = '94000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter une autre classe'
);
select extensions.is(
  (select count(*)::integer from public.academic_terms),
  2,
  'Un élève peut consulter les périodes de son année scolaire'
);
select extensions.is(
  (
    select count(*)::integer
    from public.academic_terms
    where id = '96000000-0000-4000-8000-000000000003'
  ),
  0,
  'Un élève ne peut pas consulter les périodes d’un autre établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.class_subjects
  ),
  0,
  'Un élève ne peut pas consulter les coefficients internes de sa classe'
);
select extensions.is(
  (select count(*)::integer from public.subjects),
  1,
  'Un élève peut consulter les matières pertinentes à sa classe'
);
select extensions.is(
  (
    select count(*)::integer
    from public.subjects
    where id = '97000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter les matières d’une autre classe'
);
select extensions.is(
  (select count(*)::integer from public.daily_attendance),
  1,
  'Un élève peut consulter ses propres présences'
);
select extensions.is(
  (
    select count(*)::integer
    from public.daily_attendance
    where student_enrollment_id = 'a3000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter les présences d’un autre élève'
);
select extensions.is(
  (select count(*)::integer from public.school_assessments),
  1,
  'Un élève peut consulter les évaluations de sa classe'
);
select extensions.is(
  (
    select count(*)::integer
    from public.school_assessments
    where id = '99000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter les évaluations d’une autre classe'
);
select extensions.is(
  (select count(*)::integer from public.school_assessment_scores),
  1,
  'Un élève peut consulter ses propres notes'
);
select extensions.is(
  (
    select count(*)::integer
    from public.school_assessment_scores
    where student_enrollment_id = 'a3000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un élève ne peut pas consulter les notes d’un autre élève'
);
select extensions.throws_ok(
  $$
    select *
    from public.list_unlinked_student_accounts(
      '92000000-0000-4000-8000-000000000001'
    )
  $$,
  '42501',
  null,
  'Un élève ne peut pas lister les comptes élèves à relier'
);
select extensions.throws_ok(
  $$
    select public.link_student_account(
      '92000000-0000-4000-8000-000000000001',
      '95000000-0000-4000-8000-000000000002',
      '91000000-0000-4000-8000-000000000003'
    )
  $$,
  '42501',
  null,
  'Un élève ne peut pas modifier les liens de portail'
);
select extensions.throws_ok(
  $$
    insert into public.student_account_links (
      organization_id,
      student_id,
      user_id
    )
    values (
      '92000000-0000-4000-8000-000000000001',
      '95000000-0000-4000-8000-000000000002',
      '91000000-0000-4000-8000-000000000003'
    )
  $$,
  '42501',
  null,
  'Un élève ne peut pas créer directement un lien de portail'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '91000000-0000-4000-8000-000000000003';

select extensions.is(
  (select count(*)::integer from public.students),
  0,
  'Un compte élève non relié ne peut consulter aucune fiche élève'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '91000000-0000-4000-8000-000000000001';

select extensions.throws_ok(
  $$
    select public.link_student_account(
      '92000000-0000-4000-8000-000000000001',
      '95000000-0000-4000-8000-000000000001',
      '91000000-0000-4000-8000-000000000005'
    )
  $$,
  '22023',
  null,
  'La direction ne peut pas relier un compte élève d’un autre établissement'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '91000000-0000-4000-8000-000000000004';

select extensions.throws_ok(
  $$
    select public.link_student_account(
      '92000000-0000-4000-8000-000000000001',
      '95000000-0000-4000-8000-000000000002',
      '91000000-0000-4000-8000-000000000003'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas relier des comptes élèves'
);

reset role;
select * from extensions.finish();
rollback;
