create or replace function public.create_platform_organization(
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

create or replace function public.prepare_platform_director_invitation(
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
