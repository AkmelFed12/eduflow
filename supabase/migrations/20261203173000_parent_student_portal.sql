create table public.parent_student_links (
  organization_id uuid not null,
  student_id uuid not null,
  user_id uuid not null,
  linked_by uuid references public.profiles (id) on delete set null,
  linked_at timestamptz not null default now(),
  primary key (organization_id, student_id, user_id),
  foreign key (organization_id, student_id)
    references public.students (organization_id, id) on delete restrict,
  foreign key (organization_id, user_id)
    references public.memberships (organization_id, user_id) on delete cascade
);

create index parent_student_links_user_org_idx
  on public.parent_student_links (user_id, organization_id);

alter table public.parent_student_links enable row level security;
revoke all on table public.parent_student_links
from public, anon, authenticated;
grant select on table public.parent_student_links to authenticated;

create function private.is_linked_parent(
  target_organization_id uuid,
  target_student_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.parent_student_links as link
    join public.memberships as membership
      on membership.organization_id = link.organization_id
      and membership.user_id = link.user_id
    join public.organizations as organization
      on organization.id = link.organization_id
    where link.organization_id = target_organization_id
      and link.student_id = target_student_id
      and link.user_id = (select auth.uid())
      and membership.role = 'parent'
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

create or replace function private.is_linked_student(
  target_organization_id uuid,
  target_student_id uuid
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.is_linked_parent(
    target_organization_id,
    target_student_id
  ) or exists (
    select 1
    from public.student_account_links as link
    join public.memberships as membership
      on membership.organization_id = link.organization_id
      and membership.user_id = link.user_id
    join public.organizations as organization
      on organization.id = link.organization_id
    where link.organization_id = target_organization_id
      and link.student_id = target_student_id
      and link.user_id = (select auth.uid())
      and membership.role = 'student'
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

create policy parent_student_links_select_self_or_managers
  on public.parent_student_links
  for select
  to authenticated
  using (
    private.can_manage_school_records(organization_id)
    or private.is_linked_parent(organization_id, student_id)
  );

create function public.list_organization_parent_accounts(
  target_organization_id uuid
)
returns table (
  user_id uuid,
  display_name text,
  email text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.can_manage_school_records(target_organization_id) then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage parent portal links';
  end if;

  return query
  select membership.user_id, profile.display_name, auth_user.email::text
  from public.memberships as membership
  join public.profiles as profile
    on profile.id = membership.user_id
  join auth.users as auth_user
    on auth_user.id = membership.user_id
  join public.organizations as organization
    on organization.id = membership.organization_id
  where membership.organization_id = target_organization_id
    and membership.role = 'parent'
    and membership.status = 'active'
    and organization.status = 'active'
    and auth_user.email is not null
    and auth_user.email_confirmed_at is not null
  order by profile.display_name, auth_user.email
  limit 1000;
end;
$$;

create function public.list_organization_parent_links(
  target_organization_id uuid
)
returns table (
  parent_user_id uuid,
  student_id uuid,
  parent_display_name text,
  parent_email text,
  student_name text,
  school_number text
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.can_manage_school_records(target_organization_id) then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage parent portal links';
  end if;

  return query
  select
    link.user_id,
    link.student_id,
    profile.display_name,
    auth_user.email::text,
    student.full_name,
    student.school_number
  from public.parent_student_links as link
  join public.memberships as membership
    on membership.organization_id = link.organization_id
    and membership.user_id = link.user_id
  join public.profiles as profile
    on profile.id = link.user_id
  join auth.users as auth_user
    on auth_user.id = link.user_id
  join public.students as student
    on student.organization_id = link.organization_id
    and student.id = link.student_id
  where link.organization_id = target_organization_id
    and membership.role = 'parent'
    and membership.status = 'active'
  order by student.full_name, profile.display_name
  limit 1000;
end;
$$;

create function public.link_parent_to_student(
  target_organization_id uuid,
  target_student_id uuid,
  target_parent_user_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage parent portal links';
  end if;

  if not exists (
    select 1
    from public.students as student
    where student.organization_id = target_organization_id
      and student.id = target_student_id
  ) or not exists (
    select 1
    from public.memberships as membership
    join public.organizations as organization
      on organization.id = membership.organization_id
    join auth.users as auth_user
      on auth_user.id = membership.user_id
    where membership.organization_id = target_organization_id
      and membership.user_id = target_parent_user_id
      and membership.role = 'parent'
      and membership.status = 'active'
      and organization.status = 'active'
      and auth_user.email_confirmed_at is not null
  ) then
    raise exception using
      errcode = '22023',
      message = 'Student record or active parent account is invalid';
  end if;

  insert into public.parent_student_links (
    organization_id,
    student_id,
    user_id,
    linked_by
  )
  values (
    target_organization_id,
    target_student_id,
    target_parent_user_id,
    (select auth.uid())
  )
  on conflict (organization_id, student_id, user_id) do nothing;

  return found;
end;
$$;

create function public.unlink_parent_from_student(
  target_organization_id uuid,
  target_student_id uuid,
  target_parent_user_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select auth.uid()) is null
    or not private.can_manage_school_records(target_organization_id)
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to manage parent portal links';
  end if;

  delete from public.parent_student_links
  where organization_id = target_organization_id
    and student_id = target_student_id
    and user_id = target_parent_user_id;

  return found;
end;
$$;

revoke all on function private.is_linked_parent(uuid, uuid)
from public, anon;
revoke all on function private.is_linked_student(uuid, uuid)
from public, anon;
grant execute on function private.is_linked_parent(uuid, uuid)
to authenticated;
grant execute on function private.is_linked_student(uuid, uuid)
to authenticated;

revoke all on function public.list_organization_parent_accounts(uuid)
from public, anon;
revoke all on function public.list_organization_parent_links(uuid)
from public, anon;
revoke all on function public.link_parent_to_student(uuid, uuid, uuid)
from public, anon;
revoke all on function public.unlink_parent_from_student(uuid, uuid, uuid)
from public, anon;
grant execute on function public.list_organization_parent_accounts(uuid)
to authenticated;
grant execute on function public.list_organization_parent_links(uuid)
to authenticated;
grant execute on function public.link_parent_to_student(uuid, uuid, uuid)
to authenticated;
grant execute on function public.unlink_parent_from_student(uuid, uuid, uuid)
to authenticated;
