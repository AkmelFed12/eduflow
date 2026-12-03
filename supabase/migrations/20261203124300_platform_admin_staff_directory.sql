create function public.count_platform_staff_members()
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
  staff_count bigint;
begin
  if (select auth.uid()) is null
    or not private.is_platform_admin()
  then
    raise exception using
      errcode = '42501',
      message = 'Not authorized to list platform staff';
  end if;

  select count(*)
  into staff_count
  from public.memberships as membership
  where membership.role::text in (
    'director',
    'secretary',
    'academic_coordinator',
    'teacher',
    'accountant'
  );

  return staff_count;
end;
$$;

create function public.list_platform_staff_members(
  target_offset integer,
  target_limit integer
)
returns table (
  membership_id uuid,
  organization_name text,
  display_name text,
  email text,
  member_role text,
  membership_status text,
  organization_status text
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
      message = 'Not authorized to list platform staff';
  end if;

  if target_offset is null
    or target_offset < 0
    or target_offset > 1000000
    or target_limit is null
    or target_limit not between 1 and 100
  then
    raise exception using
      errcode = '22023',
      message = 'Invalid platform staff page';
  end if;

  return query
  select
    membership.id,
    organization.name,
    profile.display_name,
    auth_user.email,
    membership.role::text,
    membership.status::text,
    organization.status::text
  from public.memberships as membership
  join public.organizations as organization
    on organization.id = membership.organization_id
  join public.profiles as profile
    on profile.id = membership.user_id
  join auth.users as auth_user
    on auth_user.id = membership.user_id
  where membership.role::text in (
    'director',
    'secretary',
    'academic_coordinator',
    'teacher',
    'accountant'
  )
  order by
    organization.name,
    membership.role::text,
    profile.display_name,
    membership.id
  limit target_limit
  offset target_offset;
end;
$$;

revoke all on function public.count_platform_staff_members()
  from public, anon, authenticated;
revoke all on function public.list_platform_staff_members(integer, integer)
  from public, anon, authenticated;

grant execute on function public.count_platform_staff_members()
  to authenticated;
grant execute on function public.list_platform_staff_members(integer, integer)
  to authenticated;
