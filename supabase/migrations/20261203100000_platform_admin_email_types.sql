create or replace function public.list_platform_admin_accounts()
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
    auth_user.email::text,
    profile.display_name::text,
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
