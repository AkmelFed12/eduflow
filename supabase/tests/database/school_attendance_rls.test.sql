begin;

select extensions.plan(45);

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
    '52000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'attendance-director-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '52000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'attendance-secretary-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '52000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'attendance-teacher-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '52000000-0000-4000-8000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'attendance-unassigned-teacher@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '52000000-0000-4000-8000-000000000005',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'attendance-director-b@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '52000000-0000-4000-8000-000000000006',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'attendance-coordinator-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('52000000-0000-4000-8000-000000000001', 'Direction présence A'),
  ('52000000-0000-4000-8000-000000000002', 'Secrétariat présence A'),
  ('52000000-0000-4000-8000-000000000003', 'Enseignant affecté A'),
  ('52000000-0000-4000-8000-000000000004', 'Enseignant non affecté A'),
  ('52000000-0000-4000-8000-000000000005', 'Direction présence B'),
  ('52000000-0000-4000-8000-000000000006', 'Responsable pédagogique A');

insert into public.organizations (id, name, slug)
values
  (
    '51000000-0000-4000-8000-000000000001',
    'École présence A',
    'ecole-presence-a'
  ),
  (
    '51000000-0000-4000-8000-000000000002',
    'École présence B',
    'ecole-presence-b'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '51000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000001',
    'director',
    'active'
  ),
  (
    '51000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000002',
    'secretary',
    'active'
  ),
  (
    '51000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000003',
    'teacher',
    'active'
  ),
  (
    '51000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000004',
    'teacher',
    'active'
  ),
  (
    '51000000-0000-4000-8000-000000000002',
    '52000000-0000-4000-8000-000000000005',
    'director',
    'active'
  ),
  (
    '51000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000006',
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
    '53000000-0000-4000-8000-000000000001',
    '51000000-0000-4000-8000-000000000001',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  ),
  (
    '53000000-0000-4000-8000-000000000002',
    '51000000-0000-4000-8000-000000000002',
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
    '54000000-0000-4000-8000-000000000001',
    '51000000-0000-4000-8000-000000000001',
    '53000000-0000-4000-8000-000000000001',
    '6e A'
  ),
  (
    '54000000-0000-4000-8000-000000000002',
    '51000000-0000-4000-8000-000000000001',
    '53000000-0000-4000-8000-000000000001',
    '5e A'
  ),
  (
    '54000000-0000-4000-8000-000000000003',
    '51000000-0000-4000-8000-000000000002',
    '53000000-0000-4000-8000-000000000002',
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
    '55000000-0000-4000-8000-000000000001',
    '51000000-0000-4000-8000-000000000001',
    'Élève présence A1',
    'A-001'
  ),
  (
    '55000000-0000-4000-8000-000000000002',
    '51000000-0000-4000-8000-000000000001',
    'Élève présence A2',
    'A-002'
  ),
  (
    '55000000-0000-4000-8000-000000000003',
    '51000000-0000-4000-8000-000000000001',
    'Élève retiré A',
    'A-003'
  ),
  (
    '55000000-0000-4000-8000-000000000004',
    '51000000-0000-4000-8000-000000000001',
    'Élève présence classe 5e',
    'A-004'
  ),
  (
    '55000000-0000-4000-8000-000000000005',
    '51000000-0000-4000-8000-000000000002',
    'Élève autre établissement',
    'B-001'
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
    '56000000-0000-4000-8000-000000000001',
    '51000000-0000-4000-8000-000000000001',
    '55000000-0000-4000-8000-000000000001',
    '53000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    'enrolled'
  ),
  (
    '56000000-0000-4000-8000-000000000002',
    '51000000-0000-4000-8000-000000000001',
    '55000000-0000-4000-8000-000000000002',
    '53000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    'enrolled'
  ),
  (
    '56000000-0000-4000-8000-000000000003',
    '51000000-0000-4000-8000-000000000001',
    '55000000-0000-4000-8000-000000000003',
    '53000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    'withdrawn'
  ),
  (
    '56000000-0000-4000-8000-000000000004',
    '51000000-0000-4000-8000-000000000001',
    '55000000-0000-4000-8000-000000000004',
    '53000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000002',
    'enrolled'
  ),
  (
    '56000000-0000-4000-8000-000000000005',
    '51000000-0000-4000-8000-000000000002',
    '55000000-0000-4000-8000-000000000005',
    '53000000-0000-4000-8000-000000000002',
    '54000000-0000-4000-8000-000000000003',
    'enrolled'
  );

select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.school_class_teacher_assignments'::regclass
  ),
  'Les affectations enseignant-classe activent RLS'
);
select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'public.daily_attendance'::regclass
  ),
  'Les présences quotidiennes activent RLS'
);
select extensions.ok(
  not has_table_privilege(
    'authenticated',
    'public.daily_attendance',
    'INSERT'
  ),
  'Les clients authentifiés ne peuvent pas écrire directement les présences'
);
select extensions.ok(
  not has_table_privilege(
    'authenticated',
    'public.daily_attendance',
    'UPDATE'
  ),
  'Les clients authentifiés ne peuvent pas modifier directement les présences'
);
select extensions.ok(
  not has_table_privilege(
    'authenticated',
    'public.school_class_teacher_assignments',
    'INSERT'
  ),
  'Les clients authentifiés ne peuvent pas créer directement des affectations'
);

set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000001';

select extensions.is(
  (
    select count(*)::integer
    from public.list_assignable_school_teachers(
      '51000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'La direction ne reçoit que les enseignants actifs à affecter'
);
select extensions.ok(
  public.assign_school_class_teacher(
    '51000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000003'
  ),
  'La direction peut affecter un enseignant actif à une classe'
);
select extensions.ok(
  not public.assign_school_class_teacher(
    '51000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    '52000000-0000-4000-8000-000000000003'
  ),
  'Une affectation identique n’est pas créée deux fois'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_class_teacher_assignments(
      '51000000-0000-4000-8000-000000000001'
    )
  ),
  1,
  'La direction peut consulter les affectations de son établissement'
);
select extensions.throws_ok(
  $$
    select public.assign_school_class_teacher(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '52000000-0000-4000-8000-000000000005'
    )
  $$,
  '22023',
  null,
  'Une affectation ne peut pas cibler un compte d’un autre établissement'
);
select extensions.throws_ok(
  $$
    insert into public.school_class_teacher_assignments (
      organization_id,
      academic_year_id,
      class_id,
      teacher_user_id,
      assigned_by
    )
    values (
      '51000000-0000-4000-8000-000000000001',
      '53000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '52000000-0000-4000-8000-000000000004',
      '52000000-0000-4000-8000-000000000001'
    )
  $$,
  '42501',
  null,
  'La direction doit utiliser la fonction contrôlée pour créer une affectation'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000003';

select extensions.is(
  (
    select count(*)::integer
    from public.school_classes
    where organization_id = '51000000-0000-4000-8000-000000000001'
  ),
  1,
  'Un enseignant ne voit que ses classes affectées'
);
select extensions.is(
  (
    select count(*)::integer
    from public.academic_years
    where organization_id = '51000000-0000-4000-8000-000000000001'
  ),
  1,
  'Un enseignant ne voit que les années de ses classes affectées'
);
select extensions.is(
  (select count(*)::integer from public.students),
  0,
  'L’accès aux présences ne donne pas un accès direct aux fiches élèves'
);
select extensions.is(
  (select count(*)::integer from public.student_enrollments),
  0,
  'L’accès aux présences ne donne pas un accès direct aux inscriptions'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12'
    )
  ),
  2,
  'Le registre retourne uniquement les élèves actuellement inscrits'
);
select extensions.is(
  public.record_daily_attendance(
    '51000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    '2026-10-12',
    '[
      {"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"present"},
      {"enrollment_id":"56000000-0000-4000-8000-000000000002","status":"absent"}
    ]'::jsonb
  ),
  2,
  'Un enseignant affecté peut enregistrer un appel complet'
);
select extensions.is(
  (select count(*)::integer from public.daily_attendance),
  2,
  'Chaque élève de l’appel possède une présence isolée'
);
select extensions.throws_ok(
  $$
    insert into public.daily_attendance (
      organization_id,
      academic_year_id,
      class_id,
      student_enrollment_id,
      school_date,
      status,
      marked_by
    )
    values (
      '51000000-0000-4000-8000-000000000001',
      '53000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '56000000-0000-4000-8000-000000000001',
      '2026-10-12',
      'late',
      '52000000-0000-4000-8000-000000000003'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas contourner la fonction atomique'
);
select extensions.throws_ok(
  $$
    update public.daily_attendance
    set status = 'late'
    where organization_id = '51000000-0000-4000-8000-000000000001'
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas modifier directement une présence'
);
select extensions.is(
  public.record_daily_attendance(
    '51000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000001',
    '2026-10-12',
    '[
      {"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"late"},
      {"enrollment_id":"56000000-0000-4000-8000-000000000002","status":"present"}
    ]'::jsonb
  ),
  2,
  'Un enseignant affecté peut corriger un appel existant'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12'
    )
    where recorded_status = 'late'
  ),
  1,
  'Le registre reflète le statut corrigé'
);
select extensions.throws_ok(
  $$
    select public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000002',
      '2026-10-12'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas consulter le registre d’une classe non affectée'
);
select extensions.throws_ok(
  $$
    select public.record_daily_attendance(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12',
      '[{"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"present"}]'::jsonb
    )
  $$,
  '22023',
  null,
  'Un appel incomplet est refusé sans remplacer les présences existantes'
);
select extensions.throws_ok(
  $$
    select public.record_daily_attendance(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12',
      '[
        {"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"present"},
        {"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"absent"}
      ]'::jsonb
    )
  $$,
  '22023',
  null,
  'Un appel contenant des élèves en double est refusé'
);
select extensions.throws_ok(
  $$
    select public.record_daily_attendance(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12',
      '[
        {"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"unknown"},
        {"enrollment_id":"56000000-0000-4000-8000-000000000002","status":"present"}
      ]'::jsonb
    )
  $$,
  '22023',
  null,
  'Un statut inconnu est refusé'
);
select extensions.throws_ok(
  $$
    select public.record_daily_attendance(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12',
      '{"not":"an array"}'::jsonb
    )
  $$,
  '22023',
  'Attendance records must be an array of at most 1000 entries',
  'Un objet JSON non tableau est refusé avec une erreur contrôlée'
);
select extensions.throws_ok(
  $$
    select public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2028-08-01'
    )
  $$,
  '22023',
  null,
  'La date doit appartenir à l’année scolaire de la classe'
);
select extensions.throws_ok(
  $$
    select public.list_school_class_teacher_assignments(
      '51000000-0000-4000-8000-000000000001'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas consulter la liste des affectations de son établissement'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000004';

select extensions.is(
  (
    select count(*)::integer
    from public.school_classes
    where organization_id = '51000000-0000-4000-8000-000000000001'
  ),
  0,
  'Un enseignant non affecté ne voit aucune classe'
);
select extensions.throws_ok(
  $$
    select public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12'
    )
  $$,
  '42501',
  null,
  'Un enseignant non affecté ne peut pas consulter un registre'
);
select extensions.throws_ok(
  $$
    select public.assign_school_class_teacher(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '52000000-0000-4000-8000-000000000004'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas s’affecter lui-même'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000005';

select extensions.throws_ok(
  $$
    select public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12'
    )
  $$,
  '42501',
  null,
  'Une direction d’un autre établissement ne peut pas consulter le registre'
);
select extensions.throws_ok(
  $$
    select public.record_daily_attendance(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12',
      '[
        {"enrollment_id":"56000000-0000-4000-8000-000000000001","status":"present"},
        {"enrollment_id":"56000000-0000-4000-8000-000000000002","status":"present"}
      ]'::jsonb
    )
  $$,
  '42501',
  null,
  'Une direction d’un autre établissement ne peut pas enregistrer un appel'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000001';

select extensions.ok(
  public.remove_school_class_teacher_assignment(
    '51000000-0000-4000-8000-000000000001',
    (
      select assignment_id
      from public.list_school_class_teacher_assignments(
        '51000000-0000-4000-8000-000000000001'
      )
      limit 1
    )
  ),
  'La direction peut révoquer une affectation'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_class_teacher_assignments(
      '51000000-0000-4000-8000-000000000001'
    )
  ),
  0,
  'Une affectation révoquée disparaît de la liste de gestion'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000003';

select extensions.is(
  (
    select count(*)::integer
    from public.school_classes
    where organization_id = '51000000-0000-4000-8000-000000000001'
  ),
  0,
  'La révocation retire immédiatement l’accès à la classe'
);
select extensions.throws_ok(
  $$
    select public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000001',
      '2026-10-12'
    )
  $$,
  '42501',
  null,
  'La révocation retire immédiatement l’accès au registre'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000002';

select extensions.throws_ok(
  $$
    select public.assign_school_class_teacher(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000002',
      '52000000-0000-4000-8000-000000000004'
    )
  $$,
  '42501',
  null,
  'Le secrétariat ne peut pas affecter un enseignant'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_daily_attendance_roster(
      '51000000-0000-4000-8000-000000000001',
      '54000000-0000-4000-8000-000000000002',
      '2026-10-12'
    )
  ),
  1,
  'Le secrétariat peut consulter le roster de la classe affectée'
);
select extensions.throws_ok(
  $$
    select public.remove_school_class_teacher_assignment(
      '51000000-0000-4000-8000-000000000001',
      '57000000-0000-4000-8000-000000000001'
    )
  $$,
  '42501',
  null,
  'Le secrétariat ne peut pas révoquer une affectation'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '52000000-0000-4000-8000-000000000006';

select extensions.is(
  (
    select count(*)::integer
    from public.list_assignable_school_teachers(
      '51000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'Le responsable pédagogique peut lister les enseignants actifs'
);
select extensions.ok(
  public.assign_school_class_teacher(
    '51000000-0000-4000-8000-000000000001',
    '54000000-0000-4000-8000-000000000002',
    '52000000-0000-4000-8000-000000000004'
  ),
  'Le responsable pédagogique peut affecter un enseignant'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_school_class_teacher_assignments(
      '51000000-0000-4000-8000-000000000001'
    )
  ),
  1,
  'Le responsable pédagogique peut consulter les affectations'
);
select extensions.ok(
  public.remove_school_class_teacher_assignment(
    '51000000-0000-4000-8000-000000000001',
    (
      select assignment_id
      from public.list_school_class_teacher_assignments(
        '51000000-0000-4000-8000-000000000001'
      )
      limit 1
    )
  ),
  'Le responsable pédagogique peut révoquer une affectation'
);

select * from extensions.finish();
rollback;
