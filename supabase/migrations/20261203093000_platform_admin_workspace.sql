alter table private.organization_invitations
  drop constraint if exists organization_invitations_role_check;

alter table private.organization_invitations
  add constraint organization_invitations_role_allowed_check
  check (
    role in (
      'director',
      'secretary',
      'teacher',
      'accountant',
      'parent',
      'student'
    )
  );

create function public.is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select auth.uid()) is not null
    and private.is_platform_admin();
$$;

create function public.list_platform_admin_organizations()
returns table (
  organization_id uuid,
  organization_name text,
  organization_slug text,
  organization_status public.organization_status,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage platform organizations';
  end if;

  return query
  select
    organization.id,
    organization.name,
    organization.slug,
    organization.status,
    organization.created_at
  from public.organizations as organization
  order by organization.created_at desc, organization.name
  limit 500;
end;
$$;

create function public.list_platform_admin_accounts()
returns table (
  user_id uuid,
  email text,
  display_name text,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage platform administrators';
  end if;

  return query
  select
    admin.user_id,
    auth_user.email,
    profile.display_name,
    admin.created_at
  from public.platform_admins as admin
  join auth.users as auth_user
    on auth_user.id = admin.user_id
  left join public.profiles as profile
    on profile.id = admin.user_id
  order by admin.created_at, admin.user_id
  limit 100;
end;
$$;

create function public.list_platform_director_invitations()
returns table (
  invitation_id uuid,
  organization_name text,
  email text,
  display_name text,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage platform invitations';
  end if;

  return query
  select
    invitation.id,
    organization.name,
    invitation.email,
    invitation.display_name,
    invitation.expires_at
  from private.organization_invitations as invitation
  join public.organizations as organization
    on organization.id = invitation.organization_id
  where invitation.role = 'director'
    and invitation.status = 'pending'
  order by invitation.created_at desc
  limit 100;
end;
$$;

create function public.create_platform_organization(
  target_name text,
  target_slug text,
  target_director_email text,
  target_director_name text
)
returns table (
  organization_id uuid,
  invitation_id uuid,
  director_user_id uuid
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  normalized_name text := btrim(target_name);
  normalized_slug text := lower(btrim(target_slug));
  normalized_email text := lower(btrim(target_director_email));
  normalized_director_name text := btrim(target_director_name);
  created_organization_id uuid;
  created_invitation_id uuid;
  existing_director_id uuid;
  existing_director_confirmed_at timestamptz;
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to create platform organizations';
  end if;

  if target_name is null
    or length(normalized_name) not between 2 and 160
    or target_slug is null
    or length(normalized_slug) not between 1 and 160
    or normalized_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$'
    or target_director_email is null
    or length(normalized_email) not between 3 and 254
    or normalized_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
    or target_director_name is null
    or length(normalized_director_name) not between 1 and 160
  then
    raise exception using
      errcode = '22023',
      message = 'Invalid platform organization or director details';
  end if;

  insert into public.organizations (name, slug)
  values (normalized_name, normalized_slug)
  returning id into created_organization_id;

  select auth_user.id, auth_user.email_confirmed_at
  into existing_director_id, existing_director_confirmed_at
  from auth.users as auth_user
  where lower(auth_user.email) = normalized_email;

  if existing_director_id is not null then
    if existing_director_confirmed_at is null then
      raise exception using
        errcode = '22023',
        message = 'The director account email must be confirmed';
    end if;

    insert into public.profiles (id, display_name)
    values (existing_director_id, normalized_director_name)
    on conflict (id) do nothing;

    insert into public.memberships (
      organization_id,
      user_id,
      role,
      status
    )
    values (
      created_organization_id,
      existing_director_id,
      'director',
      'active'
    );
  else
    insert into private.organization_invitations (
      organization_id,
      email,
      display_name,
      role,
      invited_by
    )
    values (
      created_organization_id,
      normalized_email,
      normalized_director_name,
      'director',
      (select auth.uid())
    )
    returning id into created_invitation_id;
  end if;

  return query
  select
    created_organization_id,
    created_invitation_id,
    existing_director_id;
end;
$$;

create function public.set_platform_organization_status(
  target_organization_id uuid,
  target_status public.organization_status
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to change organization status';
  end if;

  if target_status is null
    or target_status not in ('active', 'suspended')
  then
    raise exception using
      errcode = '22023',
      message = 'Only active or suspended status is supported';
  end if;

  update public.organizations as organization
  set status = target_status
  where organization.id = target_organization_id
    and organization.status in ('active', 'suspended');

  return found;
end;
$$;

create function public.prepare_platform_director_invitation(
  target_invitation_id uuid
)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  invitation_email text;
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to send platform invitations';
  end if;

  update private.organization_invitations as invitation
  set expires_at = now() + interval '7 days'
  where invitation.id = target_invitation_id
    and invitation.role = 'director'
    and invitation.status = 'pending'
    and exists (
      select 1
      from public.organizations as organization
      where organization.id = invitation.organization_id
        and organization.status = 'active'
    )
  returning invitation.email into invitation_email;

  return invitation_email;
end;
$$;

create function public.cancel_platform_director_invitation(
  target_invitation_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to cancel platform invitations';
  end if;

  update private.organization_invitations as invitation
  set status = 'cancelled'
  where invitation.id = target_invitation_id
    and invitation.role = 'director'
    and invitation.status = 'pending';

  return found;
end;
$$;

create function public.grant_platform_admin(
  target_email text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  normalized_email text := lower(btrim(target_email));
  target_user_id uuid;
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to grant platform administrator access';
  end if;

  if target_email is null
    or length(normalized_email) not between 3 and 254
    or normalized_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
  then
    raise exception using
      errcode = '22023',
      message = 'A valid confirmed Supabase Auth email is required';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtext('eduflow.platform_admins'),
    1
  );

  select auth_user.id
  into target_user_id
  from auth.users as auth_user
  where lower(auth_user.email) = normalized_email
    and auth_user.email_confirmed_at is not null;

  if target_user_id is null then
    raise exception using
      errcode = '22023',
      message = 'A confirmed Supabase Auth account was not found';
  end if;

  insert into public.platform_admins (user_id)
  values (target_user_id)
  on conflict (user_id) do nothing;

  return found;
end;
$$;

create function public.remove_platform_admin(
  target_user_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  admin_count integer;
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to remove platform administrator access';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtext('eduflow.platform_admins'),
    1
  );

  if not exists (
    select 1
    from public.platform_admins as admin
    where admin.user_id = target_user_id
  ) then
    return false;
  end if;

  if exists (
    select 1
    from private.organization_invitations as invitation
    where invitation.invited_by = target_user_id
      and invitation.role = 'director'
      and invitation.status = 'pending'
  ) then
    raise exception using
      errcode = '22023',
      message = 'Cancel pending director invitations before removing this administrator';
  end if;

  select count(*)::integer
  into admin_count
  from public.platform_admins;

  if admin_count <= 1 then
    raise exception using
      errcode = '22023',
      message = 'The last platform administrator cannot be removed';
  end if;

  delete from public.platform_admins as admin
  where admin.user_id = target_user_id;

  return found;
end;
$$;

create or replace function public.accept_organization_invitation(
  target_invitation_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  current_email text;
  invitation private.organization_invitations%rowtype;
begin
  if current_user_id is null then
    raise exception using
      errcode = '42501',
      message = 'Authentication is required to accept an invitation';
  end if;

  select lower(auth_user.email)
  into current_email
  from auth.users as auth_user
  where auth_user.id = current_user_id
    and auth_user.email_confirmed_at is not null;

  if current_email is null then
    return false;
  end if;

  select *
  into invitation
  from private.organization_invitations
  where id = target_invitation_id
    and email = current_email
    and status = 'pending'
    and expires_at > now()
  for update;

  if not found then
    return false;
  end if;

  if not exists (
    select 1
    from public.organizations as organization
    where organization.id = invitation.organization_id
      and organization.status = 'active'
  ) or not (
    (
      invitation.role = 'director'
      and exists (
        select 1
        from public.platform_admins as admin
        where admin.user_id = invitation.invited_by
      )
    )
    or (
      invitation.role <> 'director'
      and exists (
        select 1
        from public.memberships as inviter_membership
        where inviter_membership.organization_id = invitation.organization_id
          and inviter_membership.user_id = invitation.invited_by
          and inviter_membership.role = 'director'
          and inviter_membership.status = 'active'
      )
    )
  ) then
    update private.organization_invitations
    set status = 'cancelled'
    where id = invitation.id;
    return false;
  end if;

  insert into public.profiles (id, display_name)
  values (current_user_id, invitation.display_name)
  on conflict (id) do nothing;

  insert into public.memberships (
    organization_id,
    user_id,
    role,
    status
  )
  values (
    invitation.organization_id,
    current_user_id,
    invitation.role,
    'active'
  )
  on conflict (organization_id, user_id) do nothing;

  update private.organization_invitations
  set status = 'accepted',
      accepted_at = now()
  where id = invitation.id
    and status = 'pending';

  return found;
end;
$$;

revoke all on function public.is_platform_admin()
  from public, anon, authenticated;
revoke all on function public.list_platform_admin_organizations()
  from public, anon, authenticated;
revoke all on function public.list_platform_admin_accounts()
  from public, anon, authenticated;
revoke all on function public.list_platform_director_invitations()
  from public, anon, authenticated;
revoke all on function public.create_platform_organization(text, text, text, text)
  from public, anon, authenticated;
revoke all on function public.set_platform_organization_status(
  uuid,
  public.organization_status
) from public, anon, authenticated;
revoke all on function public.prepare_platform_director_invitation(uuid)
  from public, anon, authenticated;
revoke all on function public.cancel_platform_director_invitation(uuid)
  from public, anon, authenticated;
revoke all on function public.grant_platform_admin(text)
  from public, anon, authenticated;
revoke all on function public.remove_platform_admin(uuid)
  from public, anon, authenticated;

grant execute on function public.is_platform_admin() to authenticated;
grant execute on function public.list_platform_admin_organizations()
  to authenticated;
grant execute on function public.list_platform_admin_accounts()
  to authenticated;
grant execute on function public.list_platform_director_invitations()
  to authenticated;
grant execute on function public.create_platform_organization(text, text, text, text)
  to authenticated;
grant execute on function public.set_platform_organization_status(
  uuid,
  public.organization_status
) to authenticated;
grant execute on function public.prepare_platform_director_invitation(uuid)
  to authenticated;
grant execute on function public.cancel_platform_director_invitation(uuid)
  to authenticated;
grant execute on function public.grant_platform_admin(text)
  to authenticated;
grant execute on function public.remove_platform_admin(uuid)
  to authenticated;
