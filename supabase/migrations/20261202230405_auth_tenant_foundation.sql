create type public.organization_status as enum (
  'active',
  'suspended',
  'archived'
);

create type public.membership_role as enum (
  'director',
  'secretary',
  'teacher',
  'accountant',
  'parent',
  'student'
);

create type public.membership_status as enum (
  'invited',
  'active',
  'suspended'
);

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(btrim(name)) between 2 and 160),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  status public.organization_status not null default 'active',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null check (length(btrim(display_name)) between 1 and 160),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.platform_admins (
  user_id uuid primary key references auth.users (id) on delete restrict,
  created_at timestamptz not null default now()
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  organization_id uuid not null references public.organizations (id) on delete restrict,
  user_id uuid not null references public.profiles (id) on delete cascade,
  role public.membership_role not null,
  status public.membership_status not null default 'invited',
  created_at timestamptz not null default now(),
  unique (organization_id, user_id)
);

create index memberships_user_status_org_idx
  on public.memberships (user_id, status, organization_id);
create index memberships_org_status_role_idx
  on public.memberships (organization_id, status, role);

create function private.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger organizations_set_updated_at
before update on public.organizations
for each row execute function private.set_updated_at();

create trigger profiles_set_updated_at
before update on public.profiles
for each row execute function private.set_updated_at();

create function private.is_platform_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.platform_admins as admin
    where admin.user_id = (select auth.uid())
  );
$$;

create function private.is_active_org_member(target_organization_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships as membership
    join public.organizations as organization
      on organization.id = membership.organization_id
    where membership.organization_id = target_organization_id
      and membership.user_id = (select auth.uid())
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

create function private.is_org_director(target_organization_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships as membership
    join public.organizations as organization
      on organization.id = membership.organization_id
    where membership.organization_id = target_organization_id
      and membership.user_id = (select auth.uid())
      and membership.role = 'director'
      and membership.status = 'active'
      and organization.status = 'active'
  );
$$;

alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.platform_admins enable row level security;
alter table public.memberships enable row level security;

create policy organizations_select_for_members
  on public.organizations
  for select
  to authenticated
  using (
    private.is_active_org_member(id)
    or private.is_platform_admin()
  );

create policy organizations_update_for_directors
  on public.organizations
  for update
  to authenticated
  using (private.is_org_director(id))
  with check (private.is_org_director(id));

create policy profiles_select_self
  on public.profiles
  for select
  to authenticated
  using (id = (select auth.uid()));

create policy profiles_update_self
  on public.profiles
  for update
  to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy memberships_select_self_or_director
  on public.memberships
  for select
  to authenticated
  using (
    user_id = (select auth.uid())
    or private.is_org_director(organization_id)
  );

revoke all on table
  public.organizations,
  public.profiles,
  public.platform_admins,
  public.memberships
from anon, authenticated;

grant select on table
  public.organizations,
  public.profiles,
  public.memberships
to authenticated;
grant update (name, slug) on public.organizations to authenticated;
grant update (display_name) on public.profiles to authenticated;

revoke all on function private.is_platform_admin() from public, anon;
revoke all on function private.is_active_org_member(uuid) from public, anon;
revoke all on function private.is_org_director(uuid) from public, anon;
grant execute on function private.is_platform_admin() to authenticated;
grant execute on function private.is_active_org_member(uuid) to authenticated;
grant execute on function private.is_org_director(uuid) to authenticated;