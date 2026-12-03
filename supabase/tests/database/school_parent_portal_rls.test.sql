begin;

select extensions.plan(7);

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
    'parent-portal-director@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '61000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'parent-portal-parent-a@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '61000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'parent-portal-parent-b@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('61000000-0000-4000-8000-000000000001', 'Direction parentale'),
  ('61000000-0000-4000-8000-000000000002', 'Parent A'),
  ('61000000-0000-4000-8000-000000000003', 'Parent B');

insert into public.organizations (id, name, slug)
values
  (
    '62000000-0000-4000-8000-000000000001',
    'École parents A',
    'ecole-parents-a'
  ),
  (
    '62000000-0000-4000-8000-000000000002',
    'École parents B',
    'ecole-parents-b'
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
    'parent',
    'active'
  ),
  (
    '62000000-0000-4000-8000-000000000001',
    '61000000-0000-4000-8000-000000000003',
    'parent',
    'active'
  );

insert into public.students (id, organization_id, full_name, school_number)
values
  (
    '63000000-0000-4000-8000-000000000001',
    '62000000-0000-4000-8000-000000000001',
    'Élève lié au parent A',
    'PARENT-A'
  ),
  (
    '63000000-0000-4000-8000-000000000002',
    '62000000-0000-4000-8000-000000000001',
    'Élève non lié au parent A',
    'PARENT-B'
  ),
  (
    '63000000-0000-4000-8000-000000000003',
    '62000000-0000-4000-8000-000000000002',
    'Élève autre établissement',
    'PARENT-C'
  );

insert into public.parent_student_links (
  organization_id,
  student_id,
  user_id,
  linked_by
)
values
  (
    '62000000-0000-4000-8000-000000000001',
    '63000000-0000-4000-8000-000000000001',
    '61000000-0000-4000-8000-000000000002',
    '61000000-0000-4000-8000-000000000001'
  );

set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000002';

select extensions.is(
  (
    select count(*)::integer
    from public.students
    where organization_id = '62000000-0000-4000-8000-000000000001'
  ),
  1,
  'Un parent ne voit que l’élève explicitement relié dans son établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.students
    where organization_id = '62000000-0000-4000-8000-000000000002'
  ),
  0,
  'Un parent ne voit aucun élève d’un autre établissement'
);
select extensions.is(
  (select count(*)::integer from public.parent_student_links),
  1,
  'Un parent ne voit que ses propres liens parent-enfant'
);
select extensions.throws_ok(
  $$
    select public.link_parent_to_student(
      '62000000-0000-4000-8000-000000000001',
      '63000000-0000-4000-8000-000000000002',
      '61000000-0000-4000-8000-000000000003'
    )
  $$,
  '42501',
  null,
  'Un parent ne peut pas créer de lien parent-enfant'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '61000000-0000-4000-8000-000000000001';

select extensions.ok(
  public.link_parent_to_student(
    '62000000-0000-4000-8000-000000000001',
    '63000000-0000-4000-8000-000000000002',
    '61000000-0000-4000-8000-000000000003'
  ),
  'La direction peut relier un compte parent confirmé à un élève de son établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_organization_parent_accounts(
      '62000000-0000-4000-8000-000000000001'
    )
  ),
  2,
  'La direction ne reçoit que les comptes parent actifs de son établissement'
);
select extensions.throws_ok(
  $$
    select public.link_parent_to_student(
      '62000000-0000-4000-8000-000000000002',
      '63000000-0000-4000-8000-000000000003',
      '61000000-0000-4000-8000-000000000003'
    )
  $$,
  '42501',
  null,
  'La direction ne peut pas relier un parent dans un autre établissement'
);

select * from extensions.finish();
rollback;
