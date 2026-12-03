begin;

select extensions.plan(29);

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
    '21000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'school-director@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '21000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'school-secretary@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '21000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'school-teacher@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '21000000-0000-4000-8000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'other-school-director@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '21000000-0000-4000-8000-000000000005',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'school-coordinator@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('21000000-0000-4000-8000-000000000001', 'Direction école A'),
  ('21000000-0000-4000-8000-000000000002', 'Secrétariat école A'),
  ('21000000-0000-4000-8000-000000000003', 'Enseignant école A'),
  ('21000000-0000-4000-8000-000000000004', 'Direction école B'),
  ('21000000-0000-4000-8000-000000000005', 'Responsable pédagogique école A');

insert into public.organizations (id, name, slug)
values
  (
    '11000000-0000-4000-8000-000000000001',
    'École annuaire A',
    'ecole-annuaire-a'
  ),
  (
    '11000000-0000-4000-8000-000000000002',
    'École annuaire B',
    'ecole-annuaire-b'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '11000000-0000-4000-8000-000000000001',
    '21000000-0000-4000-8000-000000000001',
    'director',
    'active'
  ),
  (
    '11000000-0000-4000-8000-000000000001',
    '21000000-0000-4000-8000-000000000002',
    'secretary',
    'active'
  ),
  (
    '11000000-0000-4000-8000-000000000001',
    '21000000-0000-4000-8000-000000000003',
    'teacher',
    'active'
  ),
  (
    '11000000-0000-4000-8000-000000000002',
    '21000000-0000-4000-8000-000000000004',
    'director',
    'active'
  ),
  (
    '11000000-0000-4000-8000-000000000001',
    '21000000-0000-4000-8000-000000000005',
    'academic_coordinator',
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
    '31000000-0000-4000-8000-000000000001',
    '11000000-0000-4000-8000-000000000001',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  ),
  (
    '31000000-0000-4000-8000-000000000002',
    '11000000-0000-4000-8000-000000000002',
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
    '32000000-0000-4000-8000-000000000001',
    '11000000-0000-4000-8000-000000000001',
    '31000000-0000-4000-8000-000000000001',
    '6e A'
  ),
  (
    '32000000-0000-4000-8000-000000000002',
    '11000000-0000-4000-8000-000000000002',
    '31000000-0000-4000-8000-000000000002',
    '6e A'
  );

insert into public.students (
  id,
  organization_id,
  full_name,
  school_number
)
values
  (
    '33000000-0000-4000-8000-000000000001',
    '11000000-0000-4000-8000-000000000001',
    'Élève école A',
    'A-001'
  ),
  (
    '33000000-0000-4000-8000-000000000002',
    '11000000-0000-4000-8000-000000000002',
    'Élève école B',
    'B-001'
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
    '34000000-0000-4000-8000-000000000001',
    '11000000-0000-4000-8000-000000000001',
    '33000000-0000-4000-8000-000000000001',
    '31000000-0000-4000-8000-000000000001',
    '32000000-0000-4000-8000-000000000001'
  ),
  (
    '34000000-0000-4000-8000-000000000002',
    '11000000-0000-4000-8000-000000000002',
    '33000000-0000-4000-8000-000000000002',
    '31000000-0000-4000-8000-000000000002',
    '32000000-0000-4000-8000-000000000002'
  );

select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.academic_years'::regclass
  ),
  'Les années scolaires activent RLS'
);
select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.school_classes'::regclass
  ),
  'Les classes activent RLS'
);
select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.students'::regclass
  ),
  'Les dossiers élèves activent RLS'
);
select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.student_enrollments'::regclass
  ),
  'Les inscriptions activent RLS'
);

set local role authenticated;
set local request.jwt.claim.sub = '21000000-0000-4000-8000-000000000001';

select extensions.is(
  (select count(*)::integer from public.academic_years),
  1,
  'Une direction ne voit que l’année scolaire de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.school_classes),
  1,
  'Une direction ne voit que les classes de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.students),
  1,
  'Une direction ne voit que les élèves de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.student_enrollments),
  1,
  'Une direction ne voit que les inscriptions de son établissement'
);
insert into public.academic_years (
  organization_id,
  name,
  starts_on,
  ends_on
)
values (
  '11000000-0000-4000-8000-000000000001',
  '2027-2028',
  '2027-09-01',
  '2028-07-01'
);
select public.create_school_class_from_catalog(
  '11000000-0000-4000-8000-000000000001',
  (
    select id
    from public.academic_years
    where organization_id = '11000000-0000-4000-8000-000000000001'
      and name = '2027-2028'
  ),
  '5E',
  'A'
);
select extensions.is(
  (
    select count(*)::integer
    from public.academic_years
    where organization_id = '11000000-0000-4000-8000-000000000001'
      and name = '2027-2028'
  ),
  1,
  'Une direction peut créer une année scolaire'
);
select extensions.is(
  (
    select count(*)::integer
    from public.school_classes
    where organization_id = '11000000-0000-4000-8000-000000000001'
      and name = '5e A'
  ),
  1,
  'Une direction peut créer une classe pour son année scolaire'
);
select extensions.ok(
  public.create_student_enrollment(
    '11000000-0000-4000-8000-000000000001',
    '31000000-0000-4000-8000-000000000001',
    '32000000-0000-4000-8000-000000000001',
    'Nouvel élève école A',
    'a-002'
  ) is not null,
  'Une direction peut créer une fiche et son inscription atomiquement'
);
select extensions.is(
  (select count(*)::integer from public.students),
  2,
  'La création ajoute une fiche élève dans son établissement'
);
select extensions.is(
  (select count(*)::integer from public.student_enrollments),
  2,
  'La création ajoute une inscription liée à l’année et à la classe'
);
select extensions.throws_ok(
  $$
    insert into public.students (organization_id, full_name)
    values ('11000000-0000-4000-8000-000000000001', 'Élève sans inscription')
  $$,
  '42501',
  null,
  'Une fiche élève ne peut pas être créée hors de la fonction atomique'
);
select extensions.throws_ok(
  $$
    select public.create_student_enrollment(
      '11000000-0000-4000-8000-000000000002',
      '31000000-0000-4000-8000-000000000002',
      '32000000-0000-4000-8000-000000000002',
      'Élève autre établissement',
      null
    )
  $$,
  '42501',
  null,
  'Une direction ne peut pas créer d’élève dans un autre établissement'
);
select extensions.throws_ok(
  $$
    select public.create_student_enrollment(
      '11000000-0000-4000-8000-000000000001',
      '31000000-0000-4000-8000-000000000001',
      '32000000-0000-4000-8000-000000000001',
      'Doublon de numéro',
      'A-001'
    )
  $$,
  '23505',
  null,
  'Un numéro scolaire déjà utilisé dans l’établissement est rejeté'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '21000000-0000-4000-8000-000000000002';

select extensions.is(
  (
    select count(*)::integer
    from public.academic_years
    where organization_id = '11000000-0000-4000-8000-000000000001'
  ),
  2,
  'Le secrétariat peut consulter les années de son établissement'
);
select extensions.throws_ok(
  $$
    insert into public.academic_years (
      organization_id,
      name,
      starts_on,
      ends_on
    )
    values (
      '11000000-0000-4000-8000-000000000001',
      '2028-2029',
      '2028-09-01',
      '2029-07-01'
    )
  $$,
  '42501',
  null,
  'Le secrétariat ne peut pas créer une année scolaire'
);
select extensions.throws_ok(
  $$
    select public.create_school_class_from_catalog(
      '11000000-0000-4000-8000-000000000001',
      '31000000-0000-4000-8000-000000000001',
      '4E',
      'A'
    )
  $$,
  '42501',
  null,
  'Le secrétariat ne peut pas créer de classe'
);
select extensions.ok(
  public.create_student_enrollment(
    '11000000-0000-4000-8000-000000000001',
    '31000000-0000-4000-8000-000000000001',
    '32000000-0000-4000-8000-000000000001',
    'Nouvel élève par secrétariat',
    null
  ) is not null,
  'Le secrétariat peut créer une fiche et une inscription'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '21000000-0000-4000-8000-000000000005';

insert into public.academic_years (
  organization_id,
  name,
  starts_on,
  ends_on
)
values (
  '11000000-0000-4000-8000-000000000001',
  '2028-2029',
  '2028-09-01',
  '2029-07-01'
);
select extensions.is(
  (
    select count(*)::integer
    from public.academic_years
    where organization_id = '11000000-0000-4000-8000-000000000001'
      and name = '2028-2029'
  ),
  1,
  'Le responsable pédagogique peut créer une année scolaire'
);
select extensions.ok(
  public.create_school_class_from_catalog(
    '11000000-0000-4000-8000-000000000001',
    (
      select id
      from public.academic_years
      where organization_id = '11000000-0000-4000-8000-000000000001'
        and name = '2028-2029'
    ),
    '4E',
    'B'
  ) is not null,
  'Le responsable pédagogique peut créer une classe du catalogue'
);
select extensions.throws_ok(
  $$
    select public.create_student_enrollment(
      '11000000-0000-4000-8000-000000000001',
      '31000000-0000-4000-8000-000000000001',
      '32000000-0000-4000-8000-000000000001',
      'Élève par responsable pédagogique',
      null
    )
  $$,
  '42501',
  null,
  'Le responsable pédagogique ne peut pas gérer les inscriptions'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '21000000-0000-4000-8000-000000000003';

select extensions.is(
  (
    (select count(*) from public.academic_years)
    + (select count(*) from public.school_classes)
    + (select count(*) from public.students)
    + (select count(*) from public.student_enrollments)
  )::integer,
  0,
  'Un enseignant ne peut pas consulter l’annuaire scolaire'
);
select extensions.throws_ok(
  $$
    insert into public.academic_years (
      organization_id,
      name,
      starts_on,
      ends_on
    )
    values (
      '11000000-0000-4000-8000-000000000001',
      '2029-2030',
      '2029-09-01',
      '2030-07-01'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas créer une année scolaire'
);
select extensions.throws_ok(
  $$
    select public.create_student_enrollment(
      '11000000-0000-4000-8000-000000000001',
      '31000000-0000-4000-8000-000000000001',
      '32000000-0000-4000-8000-000000000001',
      'Élève par enseignant',
      null
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas créer une fiche élève'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '21000000-0000-4000-8000-000000000004';

select extensions.is(
  (
    (select count(*) from public.academic_years)
    + (select count(*) from public.school_classes)
    + (select count(*) from public.students)
    + (select count(*) from public.student_enrollments)
  )::integer,
  4,
  'La direction d’un autre établissement ne voit que ses propres dossiers'
);
select extensions.throws_ok(
  $$
    select public.create_student_enrollment(
      '11000000-0000-4000-8000-000000000001',
      '31000000-0000-4000-8000-000000000001',
      '32000000-0000-4000-8000-000000000001',
      'Élève autre établissement',
      null
    )
  $$,
  '42501',
  null,
  'Une direction ne peut pas créer d’élève dans un autre établissement'
);
select extensions.throws_ok(
  $$
    insert into public.school_classes (
      organization_id,
      academic_year_id,
      name
    )
    values (
      '11000000-0000-4000-8000-000000000002',
      '31000000-0000-4000-8000-000000000001',
      'Classe inter-établissements'
    )
  $$,
  '42501',
  null,
  'Une classe ne peut pas être créée directement par un client authentifié'
);

select * from extensions.finish();
rollback;
