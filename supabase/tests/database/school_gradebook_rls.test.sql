begin;

select extensions.plan(41);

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
    '81000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'gradebook-director-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '81000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'gradebook-secretary-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '81000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'gradebook-teacher-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '81000000-0000-4000-8000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'gradebook-unassigned-teacher-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '81000000-0000-4000-8000-000000000005',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'gradebook-coordinator-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '81000000-0000-4000-8000-000000000006',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'gradebook-director-b@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('81000000-0000-4000-8000-000000000001', 'Direction carnet A'),
  ('81000000-0000-4000-8000-000000000002', 'Secrétariat carnet A'),
  ('81000000-0000-4000-8000-000000000003', 'Enseignant carnet A'),
  ('81000000-0000-4000-8000-000000000004', 'Enseignant non affecté A'),
  ('81000000-0000-4000-8000-000000000005', 'Responsable pédagogique A'),
  ('81000000-0000-4000-8000-000000000006', 'Direction carnet B');

insert into public.organizations (id, name, slug)
values
  (
    '82000000-0000-4000-8000-000000000001',
    'École carnet A',
    'ecole-carnet-a'
  ),
  (
    '82000000-0000-4000-8000-000000000002',
    'École carnet B',
    'ecole-carnet-b'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '82000000-0000-4000-8000-000000000001',
    '81000000-0000-4000-8000-000000000001',
    'director',
    'active'
  ),
  (
    '82000000-0000-4000-8000-000000000001',
    '81000000-0000-4000-8000-000000000002',
    'secretary',
    'active'
  ),
  (
    '82000000-0000-4000-8000-000000000001',
    '81000000-0000-4000-8000-000000000003',
    'teacher',
    'active'
  ),
  (
    '82000000-0000-4000-8000-000000000001',
    '81000000-0000-4000-8000-000000000004',
    'teacher',
    'active'
  ),
  (
    '82000000-0000-4000-8000-000000000001',
    '81000000-0000-4000-8000-000000000005',
    'academic_coordinator',
    'active'
  ),
  (
    '82000000-0000-4000-8000-000000000002',
    '81000000-0000-4000-8000-000000000006',
    'director',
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
    '83000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  ),
  (
    '83000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000002',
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
    '84000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    '83000000-0000-4000-8000-000000000001',
    '6e A'
  ),
  (
    '84000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000002',
    '83000000-0000-4000-8000-000000000002',
    '6e A'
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
    '87000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    '83000000-0000-4000-8000-000000000001',
    'Premier trimestre',
    '2026-09-01',
    '2026-12-20'
  ),
  (
    '87000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000002',
    '83000000-0000-4000-8000-000000000002',
    'Premier trimestre',
    '2026-09-01',
    '2026-12-20'
  );

insert into public.subjects (id, organization_id, name, code)
values
  (
    '88000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    'Mathématiques carnet A',
    'MAT-GRADE-A'
  ),
  (
    '88000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000002',
    'Mathématiques carnet B',
    'MAT-GRADE-B'
  ),
  (
    '88000000-0000-4000-8000-000000000003',
    '82000000-0000-4000-8000-000000000001',
    'Français carnet A',
    'FRA-GRADE-A'
  );

insert into public.class_subjects (
  id,
  organization_id,
  academic_year_id,
  class_id,
  subject_id,
  coefficient
)
values
  (
    '89000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    '83000000-0000-4000-8000-000000000001',
    '84000000-0000-4000-8000-000000000001',
    '88000000-0000-4000-8000-000000000001',
    2
  ),
  (
    '89000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000002',
    '83000000-0000-4000-8000-000000000002',
    '84000000-0000-4000-8000-000000000002',
    '88000000-0000-4000-8000-000000000002',
    2
  ),
  (
    '89000000-0000-4000-8000-000000000003',
    '82000000-0000-4000-8000-000000000001',
    '83000000-0000-4000-8000-000000000001',
    '84000000-0000-4000-8000-000000000001',
    '88000000-0000-4000-8000-000000000003',
    1
  );

insert into public.students (id, organization_id, full_name)
values
  (
    '85000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    'Élève carnet A1'
  ),
  (
    '85000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000001',
    'Élève carnet A2'
  ),
  (
    '85000000-0000-4000-8000-000000000003',
    '82000000-0000-4000-8000-000000000002',
    'Élève carnet B'
  );

insert into public.student_enrollments (
  id,
  organization_id,
  student_id,
  academic_year_id,
  class_id,
  status
)
values
  (
    '86000000-0000-4000-8000-000000000001',
    '82000000-0000-4000-8000-000000000001',
    '85000000-0000-4000-8000-000000000001',
    '83000000-0000-4000-8000-000000000001',
    '84000000-0000-4000-8000-000000000001',
    'enrolled'
  ),
  (
    '86000000-0000-4000-8000-000000000002',
    '82000000-0000-4000-8000-000000000001',
    '85000000-0000-4000-8000-000000000002',
    '83000000-0000-4000-8000-000000000001',
    '84000000-0000-4000-8000-000000000001',
    'enrolled'
  ),
  (
    '86000000-0000-4000-8000-000000000003',
    '82000000-0000-4000-8000-000000000002',
    '85000000-0000-4000-8000-000000000003',
    '83000000-0000-4000-8000-000000000002',
    '84000000-0000-4000-8000-000000000002',
    'enrolled'
  );

insert into public.school_class_teacher_assignments (
  id,
  organization_id,
  academic_year_id,
  class_id,
  teacher_user_id
)
values (
  '90000000-0000-4000-8000-000000000001',
  '82000000-0000-4000-8000-000000000001',
  '83000000-0000-4000-8000-000000000001',
  '84000000-0000-4000-8000-000000000001',
  '81000000-0000-4000-8000-000000000003'
);

insert into public.school_class_subject_teacher_assignments (
  id,
  organization_id,
  academic_year_id,
  class_id,
  subject_id,
  teacher_user_id
)
values (
  '91000000-0000-4000-8000-000000000001',
  '82000000-0000-4000-8000-000000000001',
  '83000000-0000-4000-8000-000000000001',
  '84000000-0000-4000-8000-000000000001',
  '88000000-0000-4000-8000-000000000001',
  '81000000-0000-4000-8000-000000000003'
);

select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.school_assessments'::regclass
  ),
  'Les évaluations activent RLS'
);
select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.school_assessment_scores'::regclass
  ),
  'Les notes activent RLS'
);
select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.school_class_subject_teacher_assignments'::regclass
  ),
  'Les affectations enseignant-matière activent RLS'
);
select extensions.ok(
  not has_table_privilege(
    'authenticated',
    'public.school_assessments',
    'INSERT'
  )
    and not has_table_privilege(
      'authenticated',
      'public.school_assessment_scores',
      'INSERT'
    )
    and not has_table_privilege(
      'authenticated',
      'public.school_class_subject_teacher_assignments',
      'INSERT'
    ),
  'Les clients authentifiés ne peuvent pas écrire directement les évaluations ni les affectations'
);

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000003';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  1,
  'Un enseignant ne voit que la matière qui lui est affectée'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000002'
    )
  ),
  0,
  'Un enseignant ne voit pas le contexte pédagogique d’un autre établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessments(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'Un enseignant ne voit pas les évaluations avant leur création'
);
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000001',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000003',
      'Dictée non affectée',
      '2026-10-11',
      20
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas créer d’évaluation pour une matière non affectée'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000004';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'Un enseignant non affecté ne voit aucun contexte de notes'
);
select extensions.is(
  (select count(*)::integer from public.school_assessment_scores),
  0,
  'Un enseignant non affecté ne voit aucune note'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000002';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'Le secrétariat ne voit pas le carnet de notes'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000006';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'La direction d’un autre établissement ne voit pas ce référentiel'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000005';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'Le responsable pédagogique voit les matières de son établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_subject_teacher_assignments(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  1,
  'Le responsable pédagogique consulte les affectations par matière'
);
select extensions.is(
  public.assign_school_subject_teacher(
    '82000000-0000-4000-8000-000000000001',
    '84000000-0000-4000-8000-000000000001',
    '88000000-0000-4000-8000-000000000003',
    '81000000-0000-4000-8000-000000000003'
  ),
  true,
  'Le responsable pédagogique peut affecter un enseignant à une matière'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000003';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'L’affectation par matière ouvre le contexte correspondant à l’enseignant'
);
select extensions.lives_ok(
  $$
    select set_config(
      'test.school_assessment_two_id',
      public.create_school_assessment(
        '82000000-0000-4000-8000-000000000001',
        '87000000-0000-4000-8000-000000000001',
        '84000000-0000-4000-8000-000000000001',
        '88000000-0000-4000-8000-000000000003',
        'Dictée',
        '2026-10-11',
        20
      )::text,
      true
    )
  $$,
  'L’enseignant peut créer une évaluation dans sa matière affectée'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000005';
select extensions.is(
  public.remove_school_subject_teacher_assignment(
    '82000000-0000-4000-8000-000000000001',
    (
      select assignment.id
      from public.school_class_subject_teacher_assignments as assignment
      where assignment.organization_id =
        '82000000-0000-4000-8000-000000000001'
        and assignment.subject_id =
          '88000000-0000-4000-8000-000000000003'
        and assignment.teacher_user_id =
          '81000000-0000-4000-8000-000000000003'
    )
  ),
  true,
  'Le responsable pédagogique peut révoquer une affectation par matière'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000003';
select extensions.is(
  (
    select count(*)::integer
    from public.list_gradebook_contexts(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  1,
  'La révocation retire l’accès au contexte de la matière'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessments(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'La révocation retire l’accès aux évaluations de la matière'
);
select extensions.is(
  (
    select count(*)::integer
    from public.school_assessments
    where organization_id = '82000000-0000-4000-8000-000000000001'
      and subject_id = '88000000-0000-4000-8000-000000000003'
  ),
  0,
  'La révocation bloque aussi la lecture directe des évaluations par RLS'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000005';
select extensions.lives_ok(
  $$
    select set_config(
      'test.school_assessment_id',
      public.create_school_assessment(
        '82000000-0000-4000-8000-000000000001',
        '87000000-0000-4000-8000-000000000001',
        '84000000-0000-4000-8000-000000000001',
        '88000000-0000-4000-8000-000000000001',
        'Contrôle de rentrée',
        '2026-10-10',
        20
      )::text,
      true
    )
  $$,
  'Le responsable pédagogique peut créer une évaluation valide'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessments(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'Le responsable pédagogique consulte la liste des évaluations de son établissement'
);
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000001',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000001',
      'Évaluation hors période',
      '2027-01-05',
      20
    )
  $$,
  '23514',
  null,
  'La date d’une évaluation doit appartenir à sa période'
);
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000001',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000001',
      'Barème avec trop de décimales',
      '2026-10-12',
      20.999
    )
  $$,
  '22023',
  null,
  'Le barème maximal est limité à deux décimales'
);
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000001',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000001',
      'Contrôle de rentrée',
      '2026-10-10',
      20
    )
  $$,
  '23505',
  null,
  'Une évaluation portant le même nom et la même date ne peut pas être dupliquée'
);
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000002',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000001',
      'Contexte étranger',
      '2026-10-10',
      20
    )
  $$,
  '42501',
  null,
  'Une période d’un autre établissement ne peut pas être associée à la classe'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000003';
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessment_roster(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid
    )
  ),
  2,
  'L’enseignant affecté consulte la liste des élèves de sa classe'
);
select extensions.is(
  public.record_school_assessment_scores(
    '82000000-0000-4000-8000-000000000001',
    current_setting('test.school_assessment_id')::uuid,
    jsonb_build_array(
      jsonb_build_object(
        'enrollment_id',
        '86000000-0000-4000-8000-000000000001',
        'score',
        18.5
      ),
      jsonb_build_object(
        'enrollment_id',
        '86000000-0000-4000-8000-000000000002',
        'score',
        null
      )
    )
  ),
  2,
  'L’enseignant affecté peut enregistrer les notes de sa classe'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessment_roster(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid
    )
    where score is not null
  ),
  1,
  'Les notes enregistrées sont consultables par l’enseignant affecté'
);
select extensions.is(
  (select count(*)::integer from public.school_assessment_scores),
  1,
  'RLS autorise la lecture directe des notes par l’enseignant affecté'
);
select extensions.throws_ok(
  $$
    select public.record_school_assessment_scores(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid,
      jsonb_build_array(
        jsonb_build_object(
          'enrollment_id',
          '86000000-0000-4000-8000-000000000001',
          'score',
          20.01
        )
      )
    )
  $$,
  '22023',
  null,
  'Une note supérieure au barème est refusée'
);
select extensions.throws_ok(
  $$
    select public.record_school_assessment_scores(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid,
      jsonb_build_array(
        jsonb_build_object(
          'enrollment_id',
          '86000000-0000-4000-8000-000000000001',
          'score',
          18
        ),
        jsonb_build_object(
          'enrollment_id',
          '86000000-0000-4000-8000-000000000001',
          'score',
          17
        )
      )
    )
  $$,
  '22023',
  null,
  'Une même inscription ne peut pas être répétée dans une saisie'
);
select extensions.throws_ok(
  $$
    select public.record_school_assessment_scores(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid,
      jsonb_build_array(
        jsonb_build_object(
          'enrollment_id',
          '86000000-0000-4000-8000-000000000003',
          'score',
          18
        )
      )
    )
  $$,
  '22023',
  null,
  'Un élève d’un autre établissement ne peut pas recevoir de note'
);
select extensions.throws_ok(
  $$
    select public.record_school_assessment_scores(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid,
      jsonb_build_array(
        jsonb_build_object(
          'enrollment_id',
          '86000000-0000-4000-8000-000000000001',
          'score',
          18.555
        )
      )
    )
  $$,
  '22023',
  null,
  'Une note ayant plus de deux décimales est refusée'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000001';
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessments(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'La direction peut consulter les évaluations de son établissement'
);
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000001',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000001',
      'Évaluation créée par la direction',
      '2026-10-11',
      20
    )
  $$,
  '42501',
  null,
  'La direction supervise mais ne crée pas les évaluations'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000004';
select extensions.throws_ok(
  $$
    select public.create_school_assessment(
      '82000000-0000-4000-8000-000000000001',
      '87000000-0000-4000-8000-000000000001',
      '84000000-0000-4000-8000-000000000001',
      '88000000-0000-4000-8000-000000000001',
      'Évaluation non autorisée',
      '2026-10-11',
      20
    )
  $$,
  '42501',
  null,
  'Un enseignant non affecté ne peut pas créer d’évaluation'
);
select extensions.throws_ok(
  $$
    select public.record_school_assessment_scores(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid,
      jsonb_build_array(
        jsonb_build_object(
          'enrollment_id',
          '86000000-0000-4000-8000-000000000001',
          'score',
          18
        )
      )
    )
  $$,
  '42501',
  null,
  'Un enseignant non affecté ne peut pas saisir de notes'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000002';
select extensions.throws_ok(
  $$
    select *
    from public.list_school_assessment_roster(
      '82000000-0000-4000-8000-000000000001',
      current_setting('test.school_assessment_id')::uuid
    )
  $$,
  '42501',
  null,
  'Le secrétariat ne peut pas consulter les résultats nominatifs'
);
reset role;

set local role authenticated;
set local request.jwt.claim.sub = '81000000-0000-4000-8000-000000000006';
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_assessments(
      '82000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'La direction d’un autre établissement ne voit aucune évaluation'
);
reset role;

select * from extensions.finish();
rollback;
