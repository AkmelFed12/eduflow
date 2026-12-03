alter table private.school_prospects
  add column logo_url text
    check (logo_url is null or logo_url ~ '^https://[^[:space:]]+$');

insert into private.school_prospects (
  slug,
  name,
  school_type,
  levels,
  location,
  phone_numbers,
  contact_email,
  website_url,
  logo_url,
  research_summary,
  source_urls,
  verification_note
)
values
  (
    'groupe-scolaire-gloris',
    'Groupe Scolaire Gloris',
    'Groupe scolaire privé',
    'Maternelle, primaire, collège-lycée et formation professionnelle (Institut Polytechnique Gloris)',
    'Niangon et Toit Rouge, Abidjan',
    array[]::text[],
    null,
    'https://epgloris.com/',
    'https://epgloris.com/img/LOGO%20GLORIS.jpg',
    'Le site officiel présente ses pôles maternelle-primaire, collège et Institut Polytechnique à Abidjan. Aucun partenariat EDUFLOW n’est confirmé.',
    array[
      'https://epgloris.com/',
      'https://epgloris.com/img/LOGO%20GLORIS.jpg'
    ],
    'Logo et informations consultés sur le site officiel pour la prospection interne; vérifier les coordonnées avant contact.'
  ),
  (
    'ecole-internationale-jules-verne',
    'École Internationale Jules Verne d’Abidjan',
    'École internationale',
    'Maternelle, élémentaire et secondaire',
    'Abidjan; adresse exacte à confirmer',
    array[]::text[],
    null,
    'https://www.ecolejulesverne-ci.net/',
    'https://www.ecolejulesverne-ci.net/wp-content/uploads/2023/01/JV_Logo_Horiz-e1673610735493.png',
    'Le site officiel présente les cycles maternelle, élémentaire et secondaire. Aucun partenariat EDUFLOW n’est confirmé.',
    array[
      'https://www.ecolejulesverne-ci.net/',
      'https://www.ecolejulesverne-ci.net/wp-content/uploads/2023/01/JV_Logo_Horiz-e1673610735493.png'
    ],
    'Logo et niveaux consultés sur le site officiel pour la prospection interne; vérifier l’adresse et les coordonnées avant contact.'
  ),
  (
    'la-farandole-internationale',
    'La Farandole Internationale',
    'Établissement scolaire international',
    'Maternelle à Terminale',
    'Deux Plateaux, Abidjan',
    array['(+225) 27 22 41 46 10'],
    null,
    'https://farandole.ci/',
    'https://farandole.ci/wp-content/uploads/2026/03/frdl-x-qefe_Plan-de-travail-1-scaled.png',
    'Le site officiel présente des cycles de la maternelle au lycée et le numéro de téléphone de l’établissement. Aucun partenariat EDUFLOW n’est confirmé.',
    array[
      'https://farandole.ci/',
      'https://farandole.ci/wp-content/uploads/2026/03/frdl-x-qefe_Plan-de-travail-1-scaled.png'
    ],
    'Logo et coordonnées consultés sur le site officiel pour la prospection interne; vérifier les informations avant contact.'
  )
on conflict (slug) do nothing;

create function public.list_platform_school_prospects_with_logos()
returns table (
  slug text,
  name text,
  school_type text,
  levels text,
  location text,
  phone_numbers text[],
  contact_email text,
  website_url text,
  logo_url text,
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
    prospect.logo_url,
    prospect.research_summary,
    prospect.source_urls,
    prospect.verification_note
  from private.school_prospects as prospect
  order by prospect.name
  limit 100;
end;
$$;

revoke all on function public.list_platform_school_prospects_with_logos()
from public, anon;
grant execute on function public.list_platform_school_prospects_with_logos()
to authenticated;
