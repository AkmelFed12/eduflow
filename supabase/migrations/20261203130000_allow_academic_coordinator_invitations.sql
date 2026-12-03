alter table private.organization_invitations
  drop constraint if exists organization_invitations_role_allowed_check;

alter table private.organization_invitations
  add constraint organization_invitations_role_allowed_check
  check (
    role in (
      'director',
      'secretary',
      'teacher',
      'accountant',
      'parent',
      'student',
      'academic_coordinator'
    )
  );
