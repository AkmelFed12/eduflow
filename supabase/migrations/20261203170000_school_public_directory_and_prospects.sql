create table public.organization_public_profiles (
  organization_id uuid primary key
    references public.organizations (id) on delete cascade,
  website_url text
    check (website_url is null or website_url ~ '^https://[^[:space:]]+$'),
  logo_url text
    check (logo_url is null or logo_url ~ '^https://[^[:space:]]+$'),
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create function private.create_organization_public_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.organization_public_profiles (organization_id)
  values (new.id)
  on conflict (organization_id) do nothing;
  return new;
end;
$$;

create trigger organizations_create_public_profile
after insert on public.organizations
for each row execute function private.create_organization_public_profile();

insert into public.organization_public_profiles (organization_id)
select organization.id
from public.organizations as organization
on conflict (organization_id) do nothing;

create trigger organization_public_profiles_set_updated_at
before update on public.organization_public_profiles
for each row execute function private.set_updated_at();

alter table public.organization_public_profiles enable row level security;
revoke all on table public.organization_public_profiles
from public, anon, authenticated;
grant select, insert, update, delete
on table public.organization_public_profiles to authenticated;

create policy organization_public_profiles_select_for_managers
  on public.organization_public_profiles
  for select
  to authenticated
  using (
    private.is_org_director(organization_id)
    or private.is_platform_admin()
  );

create policy organization_public_profiles_insert_for_managers
  on public.organization_public_profiles
  for insert
  to authenticated
  with check (
    private.is_org_director(organization_id)
    or private.is_platform_admin()
  );

create policy organization_public_profiles_update_for_managers
  on public.organization_public_profiles
  for update
  to authenticated
  using (
    private.is_org_director(organization_id)
    or private.is_platform_admin()
  )
  with check (
    private.is_org_director(organization_id)
    or private.is_platform_admin()
  );

create policy organization_public_profiles_delete_for_managers
  on public.organization_public_profiles
  for delete
  to authenticated
  using (
    private.is_org_director(organization_id)
    or private.is_platform_admin()
  );

create function public.list_public_organizations()
returns table (
  organization_id uuid,
  organization_name text,
  organization_slug text,
  website_url text,
  logo_url text
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    organization.id,
    organization.name,
    organization.slug,
    profile.website_url,
    profile.logo_url
  from public.organizations as organization
  join public.organization_public_profiles as profile
    on profile.organization_id = organization.id
  where organization.status = 'active'
    and profile.is_public
  order by organization.name
  limit 100;
$$;

revoke all on function public.list_public_organizations()
from public;
grant execute on function public.list_public_organizations()
to anon, authenticated;

create table private.school_prospects (
  slug text primary key
    check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name text not null
    check (length(btrim(name)) between 2 and 160),
  school_type text not null,
  levels text not null,
  location text not null,
  phone_numbers text[] not null default array[]::text[],
  contact_email text,
  website_url text
    check (website_url is null or website_url ~ '^https://[^[:space:]]+$'),
  research_summary text not null,
  source_urls text[] not null default array[]::text[],
  verification_note text not null default
    'Informations de prospection issues de sources secondaires; à vérifier avant tout usage externe.',
  created_at timestamptz not null default now()
);

alter table private.school_prospects enable row level security;
revoke all on table private.school_prospects
from public, anon, authenticated;
grant select on table private.school_prospects to authenticated;

create policy school_prospects_select_platform_admin
  on private.school_prospects
  for select
  to authenticated
  using (private.is_platform_admin());

insert into private.school_prospects (
  slug,
  name,
  school_type,
  levels,
  location,
  phone_numbers,
  contact_email,
  website_url,
  research_summary,
  source_urls
)
values
  (
    'cours-secondaire-sainte-therese',
    'Cours Secondaire Sainte Thérèse de Koumassi',
    'Établissement privé mixte',
    'Secondaire général, technique et professionnel; BTS tertiaire',
    'Terminus 11, Koumassi, Abidjan',
    array['07 48 71 10 54', '07 20 14 66 02'],
    'csstheresekssi@gmail.com',
    null,
    'Filières et coordonnées rapportées par des annuaires et pages sociales; vérifier auprès de l’établissement.',
    array[
      'https://univers.vie-ecoles.com/ecoles/stetherese',
      'https://ci.vie-ecoles.com/ecoles/stetherese',
      'https://www.facebook.com/p/Cours-Secondaire-Sainte-Th%C3%A9r%C3%A8se-Koumassi-100028295816750/'
    ]
  ),
  (
    'groupe-scolaire-entente',
    'Groupe Scolaire Entente',
    'Établissement privé',
    'Secondaire général et technique',
    'Koumassi Remblais, Abidjan',
    array['(+225) 27 21 36 03 78', '(+225) 07 57 16 72 66'],
    null,
    null,
    'Profil, localisation et coordonnées rapportés par des annuaires; vérifier avant toute prise de contact. Un résultat BAC 2026 fourni dans la recherche a été exclu car il est futur à la date de cette migration.',
    array[
      'https://annuaire.ecoles.ci/etablissements/groupe-scolaire-entente-koumassi-2',
      'https://alloecole.ci/profil_ecole?cd=Ecol_5ead6e52d1905',
      'https://www.goafricaonline.com/ci/131797-groupe-scolaire-entente-ecoles-secondaires-techniques-abidjan-cote-ivoire'
    ]
  ),
  (
    'groupe-scolaire-arts-metiers',
    'Groupe Scolaire des Arts et Métiers (GSAM)',
    'Établissement privé',
    'Primaire, secondaire général, technique et formations professionnelles',
    'Aklomiabla, ligne de bus 05, Koumassi, Abidjan',
    array['(+225) 27 21 36 11 32'],
    'consessand07@yahoo.fr',
    null,
    'Offre et coordonnées rapportées par des annuaires; vérifier avant usage externe.',
    array[
      'https://alloecole.ci/profil_ecole?cd=Ecol_60083b273d3b8',
      'https://annuaireci.com/entreprises/gsam-groupe-scolaire-des-arts-et-metiers-abidjan-cote-divoire/',
      'https://www.goafricaonline.com/ci/182749-gsam-ecoles-secondaires-techniques-abidjan-cote-ivoire'
    ]
  ),
  (
    'college-prive-eclosion-1',
    'Collège Privé Éclosion 1 de Koumassi Marché (CPEK)',
    'Établissement secondaire privé',
    'Secondaire',
    'Koumassi Marché, secteur Kankan-Koura, Abidjan',
    array['(+225) 01 52 60 46 81'],
    null,
    null,
    'Dénomination et coordonnées rapportées par une annonce légale et une fiche publique; vérifier avant usage externe.',
    array[
      'https://business.abidjan.net/annonces-legales/7-modification-denommination-sociale/75800-college-prive-eclosion-1-de-koumassi-marche-cpek',
      'https://www.google.com/searchviewer/10?svid=CCYSESoPCg0vZy8xMWs1OGNkbmhjGAo'
    ]
  ),
  (
    'college-prive-la-colombe',
    'Collège Privé La Colombe',
    'Établissement privé',
    'Secondaire; établissement supérieur apparenté mentionné par les sources',
    'Carrefour Colombe – Prodomo 1, Koumassi, Abidjan',
    array['(+225) 27 21 36 07 29', '21 36 04 85', '21 28 75 28'],
    null,
    null,
    'Coordonnées et rattachement rapportés par des annuaires; vérifier les informations et les entités concernées.',
    array[
      'https://alloecole.ci/profil_ecole?cd=Ecol_5ec7b5dcd9f25',
      'https://www.google.com/searchviewer/10?svid=CCYSESoPCg0vZy8xMWJ6eXEyendwGAo',
      'https://www.google.com/searchviewer/10?svid=CCYSECoOCgwvZy8xMWdfZnQ1OHcYCg'
    ]
  ),
  (
    'groupe-scolaire-baradji',
    'Groupe Scolaire Baradji',
    'Établissement privé',
    'Préscolaire et primaire',
    'Boulevard du Cameroun, Koumassi, Abidjan',
    array['(+225) 27 21 23 05 61', '(+225) 07 07 80 35 11', '(+225) 07 08 24 89 25'],
    null,
    null,
    'Catégorie et coordonnées rapportées par des annuaires; vérifier avant usage externe.',
    array[
      'https://www.goafricaonline.com/ci/597835-groupe-scolaire-baradji-ecoles-primaires-abidjan-cote-ivoire',
      'https://kelkoteh.com/quartier/koumassi/ecole/groupe-scolaire-baradji/'
    ]
  ),
  (
    'cesgt-ces-koumassi',
    'C.E.S.G.T / C.E.S Koumassi',
    'Établissement privé mixte',
    'Secondaire général et professionnel',
    'Soweto / Zoé Bruno, Koumassi Grand Carrefour, Abidjan',
    array['(+225) 27 21 56 34 13', '07 08 82 43 92', '05 05 16 67 55'],
    null,
    null,
    'Profil, ancienneté et coordonnées rapportés par des annuaires; vérifier avant usage externe.',
    array[
      'https://alloecole.ci/profil_ecole?cd=Ecol_5f6b65e1f2e7b',
      'https://data.gouv.ci/applications/liste-detablissements-secondaires-en-cote-divoire-simple-table',
      'https://ci.vie-ecoles.com/ecoles/cesk'
    ]
  ),
  (
    'groupe-scolaire-la-rochelle',
    'Groupe Scolaire La Rochelle',
    'Établissement scolaire',
    'Informations pédagogiques à confirmer avec l’établissement',
    'Koumassi Remblais, Abidjan',
    array[]::text[],
    null,
    'https://www.gsrochelle.org/',
    'Établissement prospect; présence numérique et localisation indiquées par la source officielle. Aucun partenariat EDUFLOW n’est confirmé.',
    array['https://www.gsrochelle.org/']
  );

create function public.list_platform_school_prospects()
returns table (
  slug text,
  name text,
  school_type text,
  levels text,
  location text,
  phone_numbers text[],
  contact_email text,
  website_url text,
  research_summary text,
  source_urls text[],
  verification_note text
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
      message = 'Not authorized to view school prospects';
  end if;

  return query
  select
    prospect.slug,
    prospect.name,
    prospect.school_type,
    prospect.levels,
    prospect.location,
    prospect.phone_numbers,
    prospect.contact_email,
    prospect.website_url,
    prospect.research_summary,
    prospect.source_urls,
    prospect.verification_note
  from private.school_prospects as prospect
  order by prospect.name
  limit 100;
end;
$$;

revoke all on function public.list_platform_school_prospects()
from public, anon;
grant execute on function public.list_platform_school_prospects()
to authenticated;
