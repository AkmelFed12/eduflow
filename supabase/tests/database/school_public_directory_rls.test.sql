begin;

select extensions.plan(10);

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
    '51000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'directory-director@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '51000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'directory-platform-admin@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('51000000-0000-4000-8000-000000000001', 'Direction annuaire'),
  ('51000000-0000-4000-8000-000000000002', 'Administration plateforme');

insert into public.organizations (id, name, slug)
values
  (
    '52000000-0000-4000-8000-000000000001',
    'École publique annuaire',
    'ecole-publique-annuaire'
  ),
  (
    '52000000-0000-4000-8000-000000000002',
    'École non publiée',
    'ecole-non-publiee'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '52000000-0000-4000-8000-000000000001',
    '51000000-0000-4000-8000-000000000001',
    'director',
    'active'
  );

insert into public.platform_admins (user_id)
values ('51000000-0000-4000-8000-000000000002');

update public.organization_public_profiles
set is_public = true,
    website_url = 'https://school.example.test',
    logo_url = 'https://school.example.test/logo.png'
where organization_id = '52000000-0000-4000-8000-000000000001';

set local role anon;

select extensions.is(
  (select count(*)::integer from public.list_public_organizations()),
  1,
  'L’annuaire public ne renvoie que les établissements publiés'
);
select extensions.is(
  (
    select organization_slug
    from public.list_public_organizations()
  ),
  'ecole-publique-annuaire',
  'Le répertoire public expose le slug de l’établissement publié'
);
select extensions.throws_ok(
  $$select * from public.list_platform_school_prospects()$$,
  '42501',
  null,
  'Un visiteur anonyme ne peut pas consulter les prospects'
);
select extensions.throws_ok(
  $$select * from public.list_platform_school_prospects_with_logos()$$,
  '42501',
  null,
  'Un visiteur anonyme ne peut pas consulter les prospects avec logos'
);
select extensions.throws_ok(
  $$select * from public.organization_public_profiles$$,
  '42501',
  null,
  'Un visiteur anonyme ne peut pas lire directement les profils'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '51000000-0000-4000-8000-000000000001';

select extensions.throws_ok(
  $$select * from public.list_platform_school_prospects()$$,
  '42501',
  null,
  'Une direction ne peut pas consulter les prospects plateforme'
);
select extensions.throws_ok(
  $$select * from public.list_platform_school_prospects_with_logos()$$,
  '42501',
  null,
  'Une direction ne peut pas consulter les prospects avec logos'
);
select extensions.is(
  (select count(*)::integer from private.school_prospects),
  0,
  'Une direction ne peut pas lire directement les prospects privés'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '51000000-0000-4000-8000-000000000002';

select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_school_prospects_with_logos()
  ),
  11,
  'Un administrateur plateforme peut consulter toutes les fiches de prospection privées'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_school_prospects_with_logos()
    where logo_url is not null
  ),
  3,
  'Les trois nouveaux prospects ont un logo référencé'
);

select * from extensions.finish();
rollback;
