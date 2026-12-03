create table private.organization_invitations (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null
    references public.organizations (id) on delete restrict,
  email text not null check (
    length(email) between 3 and 254
    and email = lower(btrim(email))
    and email ~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
  ),
  display_name text not null check (
    length(btrim(display_name)) between 1 and 160
  ),
  role public.membership_role not null check (role <> 'director'),
  invited_by uuid not null references auth.users (id) on delete restrict,
  status text not null default 'pending' check (
    status in ('pending', 'accepted', 'cancelled', 'expired')
  ),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '7 days',
  accepted_at timestamptz,
  check ((status = 'accepted') = (accepted_at is not null))
);

create unique index organization_invitations_pending_email_org_idx
  on private.organization_invitations (organization_id, email)
  where status = 'pending';

revoke all on table private.organization_invitations
from public, anon, authenticated;

create function public.create_organization_invitation(
  target_organization_id uuid,
  target_email text,
  target_display_name text,
  target_role public.membership_role
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  invitation_id uuid;
  normalized_email text := lower(btrim(target_email));
  normalized_display_name text := btrim(target_display_name);
begin
  if (select auth.uid()) is null
    or not private.is_org_director(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to invite members to this organization';
  end if;

  if target_role = 'director' then
    raise exception using
      errcode = '42501',
      message = 'Only platform administrators can invite directors';
  end if;

  if length(normalized_email) not between 3 and 254
    or normalized_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
    or length(normalized_display_name) not between 1 and 160
  then
    raise exception using
      errcode = '22023',
      message = 'Invalid invitation details';
  end if;

  update private.organization_invitations as invitation
  set status = 'expired'
  where invitation.organization_id = target_organization_id
    and invitation.email = normalized_email
    and invitation.status = 'pending'
    and invitation.expires_at <= now();

  insert into private.organization_invitations (
    organization_id,
    email,
    display_name,
    role,
    invited_by
  )
  values (
    target_organization_id,
    normalized_email,
    normalized_display_name,
    target_role,
    (select auth.uid())
  )
  returning id into invitation_id;

  return invitation_id;
end;
$$;

create function public.list_organization_invitations(
  target_organization_id uuid
)
returns table (
  id uuid,
  email text,
  display_name text,
  role public.membership_role,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.is_org_director(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to view invitations for this organization';
  end if;

  return query
  select
    invitation.id,
    invitation.email,
    invitation.display_name,
    invitation.role,
    invitation.expires_at
  from private.organization_invitations as invitation
  where invitation.organization_id = target_organization_id
    and invitation.status = 'pending'
    and invitation.expires_at > now()
  order by invitation.created_at desc
  limit 50;
end;
$$;

create function public.cancel_organization_invitation(
  target_invitation_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  cancelled boolean;
begin
  update private.organization_invitations as invitation
  set status = 'cancelled'
  where invitation.id = target_invitation_id
    and invitation.status = 'pending'
    and private.is_org_director(invitation.organization_id);

  cancelled := found;
  return cancelled;
end;
$$;

create function public.accept_organization_invitation(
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
  ) or not exists (
    select 1
    from public.memberships as inviter_membership
    where inviter_membership.organization_id = invitation.organization_id
      and inviter_membership.user_id = invitation.invited_by
      and inviter_membership.role = 'director'
      and inviter_membership.status = 'active'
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

create function public.cancel_own_organization_invitation(
  target_invitation_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  cancelled boolean;
begin
  update private.organization_invitations as invitation
  set status = 'cancelled'
  where invitation.id = target_invitation_id
    and invitation.invited_by = (select auth.uid())
    and invitation.status = 'pending';

  cancelled := found;
  return cancelled;
end;
$$;

revoke all on function public.create_organization_invitation(
  uuid,
  text,
  text,
  public.membership_role
) from public, anon, authenticated;
revoke all on function public.list_organization_invitations(uuid)
  from public, anon, authenticated;
revoke all on function public.cancel_organization_invitation(uuid)
  from public, anon, authenticated;
revoke all on function public.accept_organization_invitation(uuid)
  from public, anon, authenticated;
revoke all on function public.cancel_own_organization_invitation(uuid)
  from public, anon, authenticated;

grant execute on function public.create_organization_invitation(
  uuid,
  text,
  text,
  public.membership_role
) to authenticated;
grant execute on function public.list_organization_invitations(uuid)
  to authenticated;
grant execute on function public.cancel_organization_invitation(uuid)
  to authenticated;
grant execute on function public.accept_organization_invitation(uuid)
  to authenticated;
grant execute on function public.cancel_own_organization_invitation(uuid)
  to authenticated;
