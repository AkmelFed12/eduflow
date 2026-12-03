begin;

select extensions.plan(27);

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
    '61000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'catalog-director-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '61000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'catalog-teacher-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '61000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'catalog-director-b@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '61000000-0000-4000-8000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'catalog-coordinator-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '61000000-0000-4000-8000-000000000005',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'catalog-secretary-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('61000000-0000-4000-8000-000000000001', 'Direction catalogue A'),
  ('61000000-0000-4000-8000-000000000002', 'Enseignant catalogue A'),
  ('61000000-0000-4000-8000-000000000003', 'Direction catalogue B'),
  ('61000000-0000-4000-8000-000000000004', 'Responsable pédagogique catalogue A'),
  ('61000000-0000-4000-8000-000000000005', 'Secrétariat catalogue A');

insert into public.organizations (id, name, slug)
values
  (
    '62000000-0000-4000-8000-000000000001',
    'École catalogue A',
    'ecole-catalogue-a'
  ),
  (
    '62000000-0000-4000-8000-000000000002',
    'École catalogue B',
    'ecole-catalogue-b'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '62000000-0000-4000-8000-000000000001',
    '61000000-0000-4000-8000-000000000001',
    'director',
    'active'
  ),
  (
    '62000000-0000-4000-8000-000000000001',
    '61000000-0000-4000-8000-000000000002',
    'teacher',
    'active'
  ),
  (
    '62000000-0000-4000-8000-000000000002',
    '61000000-0000-4000-8000-000000000003',
    'director',
    'active'
  ),
  (
    '62000000-0000-4000-8000-000000000001',
    '61000000-0000-4000-8000-000000000004',
    'academic_coordinator',
    'active'
  ),
  (
    '62000000-0000-4000-8000-000000000001',
    '61000000-0000-4000-8000-000000000005',
    'secretary',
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
    '63000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  ),
  (
    '63000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000002',
    '2026-2027',
    '2026-09-01',
    '2027-07-01'
  );

insert into public.school_levels (
  id,
  organization_id,
  name,
  stage,
  sort_order,
  catalog_code
)
values
  (
    '64000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    'Sixième',
    'secondary',
    1,
    '6E'
  ),
  (
    '64000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000002',
    'Sixième',
    'secondary',
    1,
    '6E'
  );

insert into public.school_classes (
  id,
  organization_id,
  academic_year_id,
  level_id,
  name
)
values
  (
    '65000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    '63000000-0000-4000-8000-000000000001',
    '64000000-0000-4000-8000-000000000001',
    '6e A'
  ),
  (
    '65000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000002',
    '63000000-0000-4000-8000-000000000002',
    '64000000-0000-4000-8000-000000000002',
    '6e A'
  );

insert into public.subjects (
  id,
  organization_id,
  name,
  code,
  catalog_code
)
values
  (
    '66000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    'Mathématiques',
    'MAT',
    'MAT'
  ),
  (
    '66000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000002',
    'Mathématiques',
    'MAT',
    'MAT'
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
    '67000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    '63000000-0000-4000-8000-000000000001',
    'Premier trimestre',
    '2026-09-01',
    '2026-12-20'
  ),
  (
    '67000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000002',
    '63000000-0000-4000-8000-000000000002',
    'Premier trimestre',
    '2026-09-01',
    '2026-12-20'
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
    '68000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    '63000000-0000-4000-8000-000000000001',
    '65000000-0000-4000-8000-000000000001',
    '66000000-0000-4000-8000-000000000001',
    2
  ),
  (
    '68000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000002',
    '63000000-0000-4000-8000-000000000002',
    '65000000-0000-4000-8000-000000000002',
    '66000000-0000-4000-8000-000000000002',
    2
  );

select extensions.ok(
  (
    select count(*)::integer
    from pg_catalog.pg_class
    where oid in (
      'public.school_levels'::regclass,
      'public.academic_terms'::regclass,
      'public.subjects'::regclass,
      'public.class_subjects'::regclass,
      'public.ci_school_level_catalog'::regclass,
      'public.ci_subject_catalog'::regclass
    )
      and relrowsecurity
  ) = 6,
  'Les tables du référentiel activent RLS'
);
select extensions.is(
  (
    select count(*)::integer
    from public.ci_school_level_catalog
    where cycle = 'secondary_first'
  ),
  4,
  'Le catalogue national propose les quatre classes du premier cycle'
);
select extensions.is(
  (
    select count(*)::integer
    from public.ci_school_level_catalog
    where cycle = 'secondary_second'
  ),
  10,
  'Le catalogue général comprend les séries du second cycle'
);
select extensions.is(
  (select count(*)::integer from public.ci_subject_catalog),
  14,
  'Le catalogue national des matières est consultable'
);
select extensions.ok(
  not has_table_privilege(
    'authenticated',
    'public.ci_school_level_catalog',
    'INSERT'
  )
    and not has_table_privilege(
      'authenticated',
      'public.ci_subject_catalog',
      'UPDATE'
    ),
  'Les clients authentifiés ne peuvent pas modifier les référentiels nationaux'
);

set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000001';

select extensions.is(
  (select count(*)::integer from public.school_levels),
  1,
  'La direction ne voit que les niveaux de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.academic_terms),
  1,
  'La direction ne voit que les périodes de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.subjects),
  1,
  'La direction ne voit que les matières de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.class_subjects),
  1,
  'La direction ne voit que les associations de son établissement'
);

select public.create_school_class_from_catalog(
  '62000000-0000-4000-8000-000000000001',
  '63000000-0000-4000-8000-000000000001',
  '5E',
  'A'
);
insert into public.academic_terms (
  organization_id,
  academic_year_id,
  name,
  starts_on,
  ends_on
)
values (
  '62000000-0000-4000-8000-000000000001',
  '63000000-0000-4000-8000-000000000001',
  'Deuxième trimestre',
  '2027-01-01',
  '2027-03-31'
);
select public.assign_catalog_subject_to_class(
  '62000000-0000-4000-8000-000000000001',
  '63000000-0000-4000-8000-000000000001',
  '65000000-0000-4000-8000-000000000001',
 'FR',
  1
);

select extensions.is(
  (select count(*)::integer from public.school_levels),
  2,
  'La direction peut créer une classe depuis le référentiel national'
);
select extensions.is(
  (select count(*)::integer from public.academic_terms),
  2,
  'La direction peut créer une période scolaire'
);
select extensions.is(
  (select count(*)::integer from public.subjects),
  2,
  'La direction peut associer une matière nationale à une classe'
);
select extensions.is(
  (select count(*)::integer from public.class_subjects),
  2,
  'La direction peut associer une matière à une classe'
);

select extensions.throws_ok(
  $$
    select public.assign_catalog_subject_to_class(
      '62000000-0000-4000-8000-000000000001',
      '63000000-0000-4000-8000-000000000001',
      '65000000-0000-4000-8000-000000000002',
      'FR',
      1
    )
  $$,
  '22023',
  null,
  'Une classe d’un autre établissement ne peut pas recevoir une matière'
);
select extensions.throws_ok(
  $$
    insert into public.academic_terms (
      organization_id,
      academic_year_id,
      name,
      starts_on,
      ends_on
    )
    values (
      '62000000-0000-4000-8000-000000000001',
      '63000000-0000-4000-8000-000000000001',
      'Période hors année',
      '2027-06-30',
      '2027-07-02'
    )
  $$,
  '23514',
  null,
  'Une période ne peut pas dépasser les dates de son année scolaire'
);
select extensions.throws_ok(
  $$
    select public.update_catalog_subject_coefficient(
      '62000000-0000-4000-8000-000000000001',
      '68000000-0000-4000-8000-000000000001',
      0
    )
  $$,
  '23514',
  null,
  'Un coefficient nul est refusé'
);
select extensions.throws_ok(
  $$
    update public.academic_years
    set starts_on = '2026-10-01'
    where organization_id = '62000000-0000-4000-8000-000000000001'
      and id = '63000000-0000-4000-8000-000000000001'
  $$,
  '23514',
  null,
  'Une année ne peut pas être réduite au point d’exclure une période existante'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000002';

select extensions.is(
  (
    (select count(*) from public.school_levels)
    + (select count(*) from public.academic_terms)
    + (select count(*) from public.subjects)
    + (select count(*) from public.class_subjects)
  )::integer,
  0,
  'Un enseignant ne peut pas consulter le référentiel'
);
select extensions.throws_ok(
  $$
    insert into public.subjects (organization_id, name)
    values ('62000000-0000-4000-8000-000000000001', 'Matière interdite')
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas modifier le référentiel'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000003';

select extensions.is(
  (select count(*)::integer from public.school_levels),
  1,
  'La direction B ne voit que les niveaux de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.academic_terms),
  1,
  'La direction B ne voit que les périodes de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.subjects),
  1,
  'La direction B ne voit que les matières de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.class_subjects),
  1,
  'La direction B ne voit que les associations de son établissement'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000004';

insert into public.academic_terms (
  organization_id,
  academic_year_id,
  name,
  starts_on,
  ends_on
)
values (
  '62000000-0000-4000-8000-000000000001',
  '63000000-0000-4000-8000-000000000001',
  'Troisième trimestre',
  '2027-04-01',
  '2027-06-30'
);
select extensions.is(
  (select count(*)::integer from public.academic_terms),
  3,
  'Le responsable pédagogique peut configurer les périodes scolaires'
);
select extensions.ok(
  public.assign_catalog_subject_to_class(
    '62000000-0000-4000-8000-000000000001',
    '63000000-0000-4000-8000-000000000001',
    '65000000-0000-4000-8000-000000000001',
    'ANG',
    2
  ) is not null,
  'Le responsable pédagogique peut associer une matière nationale'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000005';

select extensions.is(
  (select count(*)::integer from public.school_levels),
  2,
  'Le secrétariat peut consulter les niveaux de son établissement'
);
select extensions.throws_ok(
  $$
    insert into public.academic_terms (
      organization_id,
      academic_year_id,
      name,
      starts_on,
      ends_on
    )
    values (
      '62000000-0000-4000-8000-000000000001',
      '63000000-0000-4000-8000-000000000001',
      'Période créée par le secrétariat',
      '2027-04-01',
      '2027-06-30'
    )
  $$,
  '42501',
  null,
  'Le secrétariat ne peut pas modifier le référentiel pédagogique'
);

select * from extensions.finish();
rollback;
