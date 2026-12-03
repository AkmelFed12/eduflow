begin;

select extensions.plan(71);

select extensions.ok(
  (
    select relrowsecurity
    from pg_catalog.pg_class
    where oid = 'private.organization_invitations'::regclass
  ),
  'La table privée des invitations active RLS'
);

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
    '20000000-0000-4000-8000-000000000001',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'director-one@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000002',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'teacher-one@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000003',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'director-two@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000004',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'platform-admin@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000005',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'new-teacher@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000006',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'other-user@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000007',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'unconfirmed-user@example.test',
    null,
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000008',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'expired-user@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000009',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'cancelled-user@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('20000000-0000-4000-8000-000000000001', 'Direction A'),
  ('20000000-0000-4000-8000-000000000002', 'Enseignant A'),
  ('20000000-0000-4000-8000-000000000003', 'Direction B'),
  ('20000000-0000-4000-8000-000000000004', 'Administration plateforme');

insert into public.organizations (id, name, slug)
values
  (
    '10000000-0000-4000-8000-000000000001',
    'Établissement A',
    'etablissement-a'
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    'Établissement B',
    'etablissement-b'
  );

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000001',
    'director',
    'active'
  ),
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000002',
    'teacher',
    'active'
  ),
  (
    '10000000-0000-4000-8000-000000000002',
    '20000000-0000-4000-8000-000000000003',
    'director',
    'active'
  );

insert into public.platform_admins (user_id)
values ('20000000-0000-4000-8000-000000000004');

insert into private.organization_invitations (
  id,
  organization_id,
  email,
  display_name,
  role,
  invited_by,
  status,
  expires_at
)
values
  (
    '30000000-0000-4000-8000-000000000001',
    '10000000-0000-4000-8000-000000000001',
    'new-teacher@example.test',
    'Nouvel enseignant',
    'teacher',
    '20000000-0000-4000-8000-000000000001',
    'pending',
    now() + interval '7 days'
  ),
  (
    '30000000-0000-4000-8000-000000000002',
    '10000000-0000-4000-8000-000000000001',
    'expired-user@example.test',
    'Invitation expirée',
    'student',
    '20000000-0000-4000-8000-000000000001',
    'pending',
    now() - interval '1 day'
  ),
  (
    '30000000-0000-4000-8000-000000000003',
    '10000000-0000-4000-8000-000000000001',
    'unconfirmed-user@example.test',
    'Compte non confirmé',
    'parent',
    '20000000-0000-4000-8000-000000000001',
    'pending',
    now() + interval '7 days'
  ),
  (
    '30000000-0000-4000-8000-000000000004',
    '10000000-0000-4000-8000-000000000001',
    'cancelled-user@example.test',
    'Invitation annulée',
    'secretary',
    '20000000-0000-4000-8000-000000000001',
    'cancelled',
    now() + interval '7 days'
  );

create temporary table platform_admin_test_setup (
  organization_slug text primary key,
  organization_id uuid not null,
  invitation_id uuid,
  director_user_id uuid
);
grant select, insert on table platform_admin_test_setup to authenticated;

set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000001';

select extensions.is(
  (select count(*)::integer from public.organizations),
  1,
  'Une direction ne voit que son établissement'
);
select extensions.is(
  (select count(*)::integer from public.memberships),
  2,
  'Une direction voit les membres de son établissement'
);
select extensions.is(
  (select count(*)::integer from public.profiles),
  1,
  'Une direction ne voit que son propre profil'
);
select extensions.throws_ok(
  $$
    update public.memberships
    set role = 'director'
    where user_id = '20000000-0000-4000-8000-000000000001'
  $$,
  '42501',
  null,
  'Une direction ne peut pas modifier directement les rôles'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000002';

select extensions.is(
  (select count(*)::integer from public.organizations),
  1,
  'Un enseignant ne voit que son établissement'
);
select extensions.is(
  (select count(*)::integer from public.memberships),
  1,
  'Un enseignant ne voit que son propre rattachement'
);
select extensions.is(
  (select count(*)::integer from public.profiles),
  1,
  'Un enseignant ne voit que son propre profil'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000003';

select extensions.is(
  (select count(*)::integer from public.organizations),
  1,
  'Un autre établissement reste isolé'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000004';

select extensions.is(
  (
    select count(*)::integer
    from public.organizations
    where slug in ('etablissement-a', 'etablissement-b')
  ),
  2,
  'L’administration plateforme voit les établissements'
);
select extensions.is(
  (select count(*)::integer from public.memberships),
  0,
  'L’administration plateforme ne voit pas les rattachements scolaires'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000001';

select extensions.ok(
  (
    select public.create_organization_invitation(
      '10000000-0000-4000-8000-000000000001',
      'another-teacher@example.test',
      'Nouvel enseignant',
      'teacher'
    ) is not null
  ),
  'Une direction peut créer une invitation pour un rôle autorisé'
);
select extensions.throws_ok(
  $$
    select public.create_organization_invitation(
      '10000000-0000-4000-8000-000000000001',
      'new-director@example.test',
      'Nouvelle direction',
      'director'
    )
  $$,
  '42501',
  null,
  'Une direction ne peut pas inviter une autre direction'
);
select extensions.throws_ok(
  $$
    select public.create_organization_invitation(
      '10000000-0000-4000-8000-000000000002',
      'other-school@example.test',
      'Autre école',
      'teacher'
    )
  $$,
  '42501',
  null,
  'Une direction ne peut pas inviter dans un autre établissement'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000002';

select extensions.throws_ok(
  $$
    select public.create_organization_invitation(
      '10000000-0000-4000-8000-000000000001',
      'another-teacher@example.test',
      'Autre enseignant',
      'teacher'
    )
  $$,
  '42501',
  null,
  'Un enseignant ne peut pas créer d’invitation'
);
select extensions.throws_ok(
  $$select * from private.organization_invitations$$,
  '42501',
  null,
  'Un utilisateur authentifié ne peut pas lire la table privée des invitations'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000001';

select extensions.is(
  (
    select count(*)::integer
    from public.list_organization_invitations(
      '10000000-0000-4000-8000-000000000001'
    )
  ),
  3,
  'La direction ne voit que les invitations en attente de son établissement'
);
select extensions.ok(
  (
    select public.create_organization_invitation(
      '10000000-0000-4000-8000-000000000001',
      'academic-coordinator@example.test',
      'Responsable pédagogique de test',
      'academic_coordinator'
    ) is not null
  ),
  'Une direction peut inviter un responsable pédagogique'
);
select extensions.throws_ok(
  $$
    select * from public.list_organization_invitations(
      '10000000-0000-4000-8000-000000000002'
    )
  $$,
  '42501',
  null,
  'La direction ne peut pas lister les invitations d’un autre établissement'
);
select extensions.ok(
  (
    with invitation as (
      select public.create_organization_invitation(
        '10000000-0000-4000-8000-000000000001',
        'cancel-me@example.test',
        'À annuler',
        'parent'
      ) as id
    )
    select public.cancel_organization_invitation(id) from invitation
  ),
  'Une direction peut annuler une invitation de son établissement'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000002';

select extensions.is(
  public.cancel_organization_invitation(
    '30000000-0000-4000-8000-000000000001'
  ),
  false,
  'Un enseignant ne peut pas annuler une invitation'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000005';

select extensions.is(
  public.accept_organization_invitation(
    '30000000-0000-4000-8000-000000000001'
  ),
  true,
  'Le destinataire confirmé peut accepter son invitation'
);
select extensions.is(
  (select count(*)::integer from public.profiles),
  1,
  'L’acceptation crée un profil privé pour le destinataire'
);
select extensions.is(
  (
    select count(*)::integer
    from public.memberships
    where organization_id = '10000000-0000-4000-8000-000000000001'
      and user_id = '20000000-0000-4000-8000-000000000005'
      and role = 'teacher'
      and status = 'active'
  ),
  1,
  'L’acceptation active uniquement le rôle prévu dans le bon établissement'
);
select extensions.is(
  public.accept_organization_invitation(
    '30000000-0000-4000-8000-000000000001'
  ),
  false,
  'Une invitation déjà acceptée ne peut pas être réutilisée'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000006';

select extensions.is(
  public.accept_organization_invitation(
    '30000000-0000-4000-8000-000000000001'
  ),
  false,
  'Un autre compte ne peut pas accepter une invitation qui ne lui est pas adressée'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000007';

select extensions.is(
  public.accept_organization_invitation(
    '30000000-0000-4000-8000-000000000003'
  ),
  false,
  'Un compte dont l’adresse n’est pas confirmée ne peut pas accepter'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000008';

select extensions.is(
  public.accept_organization_invitation(
    '30000000-0000-4000-8000-000000000002'
  ),
  false,
  'Une invitation expirée ne peut pas être acceptée'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000009';

select extensions.is(
  public.accept_organization_invitation(
    '30000000-0000-4000-8000-000000000004'
  ),
  false,
  'Une invitation annulée ne peut pas être acceptée'
);

reset role;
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
    '20000000-0000-4000-8000-000000000011',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'secretary-one@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000012',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'coordinator-one@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000013',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'accountant-one@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  ),
  (
    '20000000-0000-4000-8000-000000000014',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'parent-one@example.test',
    now(),
    '{}'::jsonb,
    '{}'::jsonb
  );

insert into public.profiles (id, display_name)
values
  ('20000000-0000-4000-8000-000000000011', 'Secrétariat A'),
  ('20000000-0000-4000-8000-000000000012', 'Responsable pédagogique A'),
  ('20000000-0000-4000-8000-000000000013', 'Comptabilité A'),
  ('20000000-0000-4000-8000-000000000014', 'Parent A');

insert into public.memberships (organization_id, user_id, role, status)
values
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000011',
    'secretary',
    'active'
  ),
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000012',
    'academic_coordinator',
    'active'
  ),
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000013',
    'accountant',
    'active'
  ),
  (
    '10000000-0000-4000-8000-000000000001',
    '20000000-0000-4000-8000-000000000014',
    'parent',
    'active'
  );

set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000004';

select extensions.is(
  public.is_platform_admin(),
  true,
  'Une fonction publique confirme uniquement le rôle plateforme courant'
);
select extensions.is(
  public.count_platform_staff_members() >= 6,
  true,
  'La liste globale compte le personnel de plusieurs établissements'
);
select extensions.is(
  (
    select count(distinct member_role)::integer
    from public.list_platform_staff_members(0, 100)
  ),
  5,
  'Les cinq rôles du personnel sont représentés'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_staff_members(0, 100)
    where member_role in ('parent', 'student')
  ),
  0,
  'Les parents et les élèves sont exclus de la liste du personnel'
);
select extensions.is(
  (select count(*)::integer from public.list_platform_staff_members(0, 2)),
  2,
  'La première page du personnel respecte sa limite'
);
select extensions.is(
  (select count(*)::integer from public.list_platform_staff_members(2, 2)),
  2,
  'La deuxième page du personnel retourne la suite'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_staff_members(
      (
        (
          public.count_platform_staff_members() - 1
        ) / 2 * 2
      )::integer,
      2
    )
  ),
  (
    select case
      when public.count_platform_staff_members() % 2 = 0 then 2
      else 1
    end
  ),
  'La dernière page expose le personnel restant'
);
select extensions.throws_ok(
  $$select * from public.list_platform_staff_members(-1, 50)$$,
  '22023',
  null,
  'Un décalage négatif est refusé pour la liste du personnel'
);
select extensions.throws_ok(
  $$select * from public.list_platform_staff_members(0, 101)$$,
  '22023',
  null,
  'Une taille de page excessive est refusée pour la liste du personnel'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_admin_organizations()
    where organization_slug in ('etablissement-a', 'etablissement-b')
  ),
  2,
  'Un administrateur plateforme peut lister les établissements'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_admin_accounts()
    where user_id = '20000000-0000-4000-8000-000000000004'
  ),
  1,
  'Un administrateur plateforme peut lister les comptes administrateurs'
);
insert into platform_admin_test_setup (
  organization_slug,
  organization_id,
  invitation_id,
  director_user_id
)
select
  'platform-invite-school',
  created.organization_id,
  created.invitation_id,
  created.director_user_id
from public.create_platform_organization(
  'Établissement invitation plateforme',
  'platform-invite-school',
  'new-platform-director@example.test',
  'Direction plateforme invitée'
) as created;
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_admin_organizations()
    where organization_slug = 'platform-invite-school'
  ),
  1,
  'La création plateforme enregistre l’établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from platform_admin_test_setup
    where organization_slug = 'platform-invite-school'
      and invitation_id is not null
      and director_user_id is null
  ),
  1,
  'La création d’un établissement prépare une invitation atomique'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_director_invitations()
    where email = 'new-platform-director@example.test'
  ),
  1,
  'Les administrateurs plateforme peuvent consulter les invitations de direction'
);
select extensions.is(
  public.prepare_platform_director_invitation(
    (
      select invitation_id
      from platform_admin_test_setup
      where organization_slug = 'platform-invite-school'
    )
  ),
  'new-platform-director@example.test',
  'Une invitation de direction peut être renvoyée par un administrateur'
);
insert into platform_admin_test_setup (
  organization_slug,
  organization_id,
  invitation_id,
  director_user_id
)
select
  'platform-existing-director-school',
  created.organization_id,
  created.invitation_id,
  created.director_user_id
from public.create_platform_organization(
  'Établissement direction existante',
  'platform-existing-director-school',
  'other-user@example.test',
  'Direction existante'
) as created;
select extensions.is(
  (
    select count(*)::integer
    from platform_admin_test_setup
    where organization_slug = 'platform-existing-director-school'
      and invitation_id is null
      and director_user_id = '20000000-0000-4000-8000-000000000006'
  ),
  1,
  'Un compte existant confirmé peut être rattaché à un nouvel établissement'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_staff_members(0, 100)
    where display_name = 'Direction existante'
      and organization_name = 'Établissement direction existante'
      and member_role = 'director'
  ),
  1,
  'Un personnel ajouté depuis la plateforme apparaît dans la liste avec son rôle'
);
select extensions.ok(
  public.set_platform_organization_status(
    (
      select organization_id
      from platform_admin_test_setup
      where organization_slug = 'platform-existing-director-school'
    ),
    'suspended'
  ),
  'Un administrateur plateforme peut suspendre un établissement'
);
select extensions.ok(
  public.set_platform_organization_status(
    (
      select organization_id
      from platform_admin_test_setup
      where organization_slug = 'platform-existing-director-school'
    ),
    'active'
  ),
  'Un administrateur plateforme peut réactiver un établissement'
);
select extensions.ok(
  public.set_platform_organization_status(
    (
      select organization_id
      from platform_admin_test_setup
      where organization_slug = 'platform-existing-director-school'
    ),
    'suspended'
  ),
  'Une suspension supplémentaire reste une opération contrôlée'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000006';

select extensions.is(
  (
    select count(*)::integer
    from public.memberships
    where organization_id = (
      select organization_id
      from platform_admin_test_setup
      where organization_slug = 'platform-existing-director-school'
    )
      and user_id = '20000000-0000-4000-8000-000000000006'
      and role = 'director'
      and status = 'active'
  ),
  1,
  'Le rattachement direct conserve le rôle direction et le statut actif'
);
select extensions.is(
  (select count(*)::integer from public.organizations),
  0,
  'La suspension retire immédiatement l’établissement des accès actifs'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000004';

select extensions.ok(
  public.set_platform_organization_status(
    (
      select organization_id
      from platform_admin_test_setup
      where organization_slug = 'platform-existing-director-school'
    ),
    'active'
  ),
  'La direction peut retrouver son accès après réactivation'
);
reset role;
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
values (
  '20000000-0000-4000-8000-000000000010',
  '00000000-0000-0000-0000-000000000000',
  'authenticated',
  'authenticated',
  'new-platform-director@example.test',
  now(),
  '{}'::jsonb,
  '{}'::jsonb
);
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000010';
select extensions.is(
  public.accept_organization_invitation(
    (
      select invitation_id
      from platform_admin_test_setup
      where organization_slug = 'platform-invite-school'
    )
  ),
  true,
  'Un compte confirmé peut accepter une invitation créée par un administrateur plateforme'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000010';

select extensions.is(
  (
    select count(*)::integer
    from public.memberships
    where organization_id = (
      select organization_id
      from platform_admin_test_setup
      where organization_slug = 'platform-invite-school'
    )
      and user_id = '20000000-0000-4000-8000-000000000010'
      and role = 'director'
      and status = 'active'
  ),
  1,
  'L’acceptation d’une invitation plateforme active la direction prévue'
);
reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000004';
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_staff_members(0, 100)
    where display_name = 'Direction plateforme invitée'
      and member_role = 'director'
  ),
  1,
  'Une direction invitée apparaît dans la liste après acceptation'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000004';

select extensions.ok(
  public.grant_platform_admin('other-user@example.test'),
  'Un administrateur peut accorder le rôle à un compte confirmé'
);
select extensions.is(
  public.grant_platform_admin('other-user@example.test'),
  false,
  'Un rôle administrateur déjà présent n’est pas dupliqué'
);
select extensions.throws_ok(
  $$select public.grant_platform_admin('unconfirmed-user@example.test')$$,
  '22023',
  null,
  'Un compte non confirmé ne peut pas devenir administrateur plateforme'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_admin_accounts()
    where user_id in (
      '20000000-0000-4000-8000-000000000004',
      '20000000-0000-4000-8000-000000000006'
    )
  ),
  2,
  'La liste des administrateurs reflète une attribution confirmée'
);
select extensions.ok(
  public.remove_platform_admin('20000000-0000-4000-8000-000000000006'),
  'Un administrateur peut retirer le rôle d’un autre administrateur'
);
select case
  when (
    select count(*)
    from public.list_platform_admin_accounts()
  ) = 1 then
    extensions.throws_ok(
      $$select public.remove_platform_admin('20000000-0000-4000-8000-000000000004')$$,
      '22023',
      null,
      'Le dernier administrateur plateforme ne peut pas être retiré'
    )
  else
    extensions.skip(
      'Testé uniquement quand la base ne contient pas d’autres administrateurs plateforme'
    )
end;
insert into platform_admin_test_setup (
  organization_slug,
  organization_id,
  invitation_id,
  director_user_id
)
select
  'platform-cancel-school',
  created.organization_id,
  created.invitation_id,
  created.director_user_id
from public.create_platform_organization(
  'Établissement invitation à annuler',
  'platform-cancel-school',
  'pending-platform@example.test',
  'Direction en attente'
) as created;
select extensions.is(
  public.cancel_platform_director_invitation(
    (
      select invitation_id
      from platform_admin_test_setup
      where organization_slug = 'platform-cancel-school'
    )
  ),
  true,
  'Un administrateur plateforme peut annuler une invitation de direction'
);
select extensions.is(
  (
    select count(*)::integer
    from public.list_platform_director_invitations()
    where email = 'pending-platform@example.test'
  ),
  0,
  'Une invitation annulée disparaît de la liste des invitations en attente'
);

reset role;
set local role authenticated;
set local request.jwt.claim.sub = '20000000-0000-4000-8000-000000000001';

select extensions.is(
  public.is_platform_admin(),
  false,
  'Une direction ne reçoit pas le rôle administrateur plateforme'
);
select extensions.throws_ok(
  $$select * from public.list_platform_admin_organizations()$$,
  '42501',
  null,
  'Une direction ne peut pas lister les établissements plateforme'
);
select extensions.throws_ok(
  $$select * from public.list_platform_staff_members(0, 50)$$,
  '42501',
  null,
  'Une direction ne peut pas consulter le personnel global'
);
select extensions.throws_ok(
  $$select public.count_platform_staff_members()$$,
  '42501',
  null,
  'Une direction ne peut pas compter le personnel global'
);
select extensions.throws_ok(
  $$
    select * from public.create_platform_organization(
      'Établissement interdit',
      'forbidden-platform-school',
      'forbidden@example.test',
      'Direction interdite'
    )
  $$,
  '42501',
  null,
  'Une direction ne peut pas créer un établissement plateforme'
);
select extensions.throws_ok(
  $$select public.grant_platform_admin('other-user@example.test')$$,
  '42501',
  null,
  'Une direction ne peut pas accorder un rôle administrateur plateforme'
);
select extensions.throws_ok(
  $$select * from public.platform_admins$$,
  '42501',
  null,
  'La table des administrateurs plateforme n’est pas directement lisible'
);
select extensions.throws_ok(
  $$
    select public.cancel_platform_director_invitation(
      (
        select invitation_id
        from platform_admin_test_setup
        where organization_slug = 'platform-cancel-school'
      )
    )
  $$,
  '42501',
  null,
  'Une direction ne peut pas annuler une invitation plateforme'
);

select * from extensions.finish();
rollback;
