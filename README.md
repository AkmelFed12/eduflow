# EDUFLOW

EDUFLOW est une application de gestion scolaire SaaS destinée aux écoles
primaires et secondaires d’Afrique francophone. L’interface initiale est en
français et le fuseau horaire métier par défaut est `Africa/Abidjan`.

## Socle technique

- Next.js App Router et TypeScript strict
- Tailwind CSS
- Supabase : PostgreSQL, Auth et Storage
- Zod pour la validation des données

L’application est organisée par domaines. Les composants serveur restent le
choix par défaut; les composants client sont réservés aux interactions
nécessaires. Les règles d’accès sensibles devront être vérifiées côté serveur
et par les politiques RLS de PostgreSQL.

## Prérequis

- Node.js LTS
- npm
- Un projet Supabase pour activer les fonctions connectées

## Installation locale

```powershell
npm install
Copy-Item .env.example .env.local
```

Renseignez ensuite les variables Supabase dans `.env.local`. Ne placez jamais
une clé `service_role` dans les variables `NEXT_PUBLIC_*` ni dans du code
exécuté dans le navigateur.

```powershell
npm run dev
```

L’application est disponible sur `http://localhost:3000`.

## Vérifications

```powershell
npm run lint
npm run typecheck
npm run build
```

Les migrations de base de données sont versionnées dans
`supabase/migrations/`. Les tests RLS sont dans `supabase/tests/database/`.
Aucun schéma de production ne doit être modifié manuellement sans migration
correspondante. Les tests de migration nécessitent Docker Desktop et se lancent avec
`npx supabase@3.5.0 test db`. La version locale du CLI reste ainsi cohérente
avec la configuration Supabase du projet.

## Configuration d’environnement

Variables d’environnement publiques :

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`
- `NEXT_PUBLIC_SITE_URL` (URL canonique de l’application, nécessaire aux liens de récupération)
- `NEXT_ALLOWED_DEV_ORIGINS` (optionnel; noms d’hôtes séparés par des virgules pour les tests locaux depuis un autre appareil)

L’exemple se trouve dans `.env.example`. Les secrets ne doivent jamais être
commités. `SUPABASE_SERVICE_ROLE_KEY` est réservée au serveur pour envoyer les
invitations et ne doit jamais être exposée au navigateur.
Les données de production doivent être fournies ou validées par l’établissement
concerné; ne présentez jamais de données fictives comme des données réelles.
L’allow-list Supabase Auth doit autoriser le callback local
`http://127.0.0.1:3000/auth/callback?*` (ou `localhost`). Le port `3301` est
également prévu pour tester une instance isolée sans interrompre celle du port
`3000`. En production, configurez le callback sur le domaine HTTPS de
l’application sans autoriser des redirections vers des domaines tiers.
Les modèles Supabase d’invitation et de récupération doivent utiliser
`{{ .RedirectTo }}` avec `{{ .TokenHash }}` et le type `invite` ou `recovery`;
les modèles locaux sont dans `supabase/templates/`. Reproduisez ce réglage dans
les modèles d’e-mail du projet hébergé avant d’activer ces parcours en production.

## Sécurité et état actuel

La première migration pose les organisations, les profils, les rattachements
et leurs politiques RLS. Les inscriptions libres sont désactivées dans la
configuration Supabase locale; la création des comptes et l’attribution des
rôles restent réservées à un parcours serveur de confiance. La connexion,
la récupération de mot de passe et la déconnexion utilisent Supabase Auth;
les routes protégées relisent la session côté serveur et les établissements
restent filtrés par RLS.

Les directions peuvent inviter le personnel, les parents et les élèves, mais
pas d’autres directions. L’administration plateforme peut créer un
établissement et inviter ou rattacher une direction dont l’adresse e-mail est
confirmée depuis `/admin`. Les invitations expirent après 7 jours et deviennent
actives uniquement après confirmation de l’adresse e-mail.

L’annuaire public ne montre que les établissements actifs dont la direction a
explicitement activé la publication du nom, du logo et du site. Les fiches de
prospection sont séparées de cet annuaire et accessibles uniquement à
l’administration plateforme; elles ne signifient pas qu’un établissement est
client ou partenaire et leurs coordonnées doivent être vérifiées avant usage.
Les parents peuvent consulter en lecture seule les inscriptions, présences et
notes des seuls élèves explicitement reliés à leur compte par la direction ou
le secrétariat.

La répartition des responsabilités suit trois espaces distincts : la direction
supervise l’établissement et invite ses membres; le **Responsable pédagogique**
(rôle adaptable aux titres locaux comme Censeur ou Directeur des études) gère
les années, classes, périodes, matières, coefficients et affectations
d’enseignants; le **Secrétariat** gère les dossiers et inscriptions des élèves.
Les actions serveur et les politiques RLS appliquent ces frontières; masquer un
formulaire dans l’interface ne constitue pas un contrôle d’accès.

Le **Référentiel pédagogique** propose les six niveaux du primaire (CP1 à CM2),
les classes du premier cycle secondaire (6e à 3e) et les classes générales du
second cycle (2nde A/C, 1ère A1/A2/C/D et Terminale A1/A2/C/D). Le choix de
classe est en cascade : cycle, niveau puis série lorsque nécessaire. Les
matières sont choisies dans le catalogue national disponible pour le cycle de
la classe; les matières et séries techniques restent à intégrer après
validation d’une liste officielle complète par classe. Les coefficients sont
saisis par l’établissement et ne sont pas préremplis à partir d’un barème
historique; il faut confirmer le barème officiel applicable à l’année et à la
série.

Les fiches d’élèves restent séparées des comptes de connexion et se limitent au
nom, à un numéro scolaire facultatif et aux informations nécessaires à
l’inscription. La direction ou le secrétariat peut relier explicitement une
fiche à un compte élève actif dont l’adresse e-mail est confirmée. Les
enseignants n’ont pas accès à l’annuaire administratif.
Les références nationales proviennent des pages et documents du Ministère de
l’Éducation nationale et de l’Alphabétisation, notamment
[l’organisation de l’enseignement](https://www.education.gouv.ci/index.php/Reseaux/enseignement),
[l’orientation en seconde](https://www.education.gouv.ci/index.php/Activite/details/49)
et [les séries du secondaire général](https://www.education.gouv.ci/index.php/Activite/details/50).

Le schéma de l’annuaire est défini dans
`20261203053800_school_directory.sql`, le premier catalogue dans
`20261203110000_school_academic_catalog.sql` et l’ajout des rôles/références
nationales dans `20261203120000_add_academic_coordinator_role.sql` et
`20261203120100_cote_ivoire_academic_reference.sql`. Le carnet d’évaluations
est défini dans `20261203120200_school_gradebook.sql`, avec des validations de
précision dans `20261203120300_validate_gradebook_precision.sql` et
`20261203120400_validate_assessment_max_score_precision.sql`. Les affectations
par matière sont définies dans
`20261203120500_school_subject_teacher_assignments.sql`. Les tests sont dans
`supabase/tests/database/school_directory_rls.test.sql`,
`supabase/tests/database/school_academic_catalog_rls.test.sql` et
`supabase/tests/database/school_attendance_rls.test.sql`,
`supabase/tests/database/school_gradebook_rls.test.sql`.

Configurez les variables Supabase dans `.env.local` avant de tester les
parcours connectés. Appliquez les migrations avec le processus Supabase de
l’environnement visé avant d’y déployer l’application.

Le module **Présences quotidiennes** permet à la direction et au Responsable
pédagogique d’affecter des enseignants actifs à leurs classes. Les enseignants
ne voient que les classes qui leur sont affectées; la direction, le secrétariat
et le Responsable pédagogique peuvent saisir l’appel selon leurs autorisations
actuelles. Chaque appel doit contenir un statut (présent, absent, en retard ou
absence justifiée) pour chaque élève actuellement inscrit et sa date doit
appartenir à l’année scolaire. L’enregistrement est atomique et les contrôles
d’accès sont appliqués par les RPC et RLS Supabase. Le schéma est défini dans
`supabase/migrations/20261203075200_school_attendance.sql` et les tests sont
dans `supabase/tests/database/school_attendance_rls.test.sql`.

Le **Carnet d’évaluations et de notes** permet au Responsable pédagogique et
aux enseignants affectés à une matière de créer des évaluations par période,
classe et matière, puis d’enregistrer les notes des élèves inscrits. La
direction peut consulter les évaluations et résultats de son établissement;
elle et le Responsable pédagogique peuvent gérer les affectations par matière.
Le Secrétariat et les enseignants non affectés à la matière n’y ont pas accès.
Chaque évaluation fixe son propre barème maximal, et les notes sont limitées à
ce barème. Les moyennes et bulletins ne sont pas encore calculés : les règles de
pondération et de publication doivent être définies et validées avant cette
étape. Les données sont protégées par RLS et des RPC qui vérifient le rôle,
l’affectation, la période et l’inscription des élèves.

Le **Portail élève** est en lecture seule et n’est visible qu’après association
explicite du compte à une fiche par la direction ou le secrétariat. L’élève
consulte ses inscriptions, ses présences et ses notes brutes, sans accès aux
dossiers d’autres élèves. Aucune moyenne ni aucun bulletin n’est calculé ou
publié. Le lien et chaque lecture sont limités par RLS; un compte non relié
reçoit une indication de contacter le secrétariat. Le schéma et les tests sont
dans `supabase/migrations/20261203162000_student_portal.sql` et
`supabase/tests/database/school_student_portal_rls.test.sql`.

Le **Portail parent** est limité aux enfants explicitement reliés au compte par
la direction ou le secrétariat. Il donne un accès en lecture seule aux mêmes
inscriptions, présences et notes brutes que le portail élève. Le contrôle
s’appuie sur `private.is_linked_student` et RLS pour restreindre chaque lecture
à l’enfant lié. Son schéma et son test dédié sont dans
`supabase/migrations/20261203173000_parent_student_portal.sql` et
`supabase/tests/database/school_parent_portal_rls.test.sql`.

L’annuaire public et le registre privé des prospects sont définis dans
`supabase/migrations/20261203170000_school_public_directory_and_prospects.sql`.
La direction active un profil public séparément; les fiches de prospection sont
réservées aux administrateurs plateforme et ne sont jamais présentées comme
des établissements clients. Les vérifications RLS sont dans
`supabase/tests/database/school_public_directory_rls.test.sql`.

L’espace **Administration plateforme** est accessible sur `/admin` uniquement
aux comptes présents dans `public.platform_admins`. La route et chaque RPC
vérifient ce rôle côté serveur/base; l’absence de lien dans la navigation n’est
pas considérée comme une protection. Les administrateurs peuvent créer des
établissements, inviter ou rattacher une direction dont l’adresse est
confirmée, suspendre/réactiver un établissement et gérer les comptes admin.
Une section explique les responsabilités de chaque rôle et liste, par pages,
les membres du personnel rattachés aux établissements avec leur nom, adresse
e-mail, établissement, rôle et statut. Les parents et élèves sont exclus de
cette liste. La consultation globale du personnel passe par des RPC limités
aux administrateurs plateforme. Le dernier administrateur ne peut pas être
retiré et les invitations de direction en attente doivent d’abord être
annulées. Cet espace ne donne aucun accès aux dossiers, inscriptions, notes ou
présences des élèves. La liste du personnel est définie dans
`supabase/migrations/20261203124300_platform_admin_staff_directory.sql`, avec
un correctif de compatibilité de type dans
`supabase/migrations/20261203124400_fix_platform_staff_email_type.sql`, et
testée dans `supabase/tests/database/auth_tenant_rls.test.sql`.

Les rôles comptable et parent sont référencés, mais leurs espaces dédiés ne sont
pas encore disponibles. Le Portail élève ne comprend ni calcul de moyenne ni
bulletin. Les descriptions de rôles dans l’administration précisent ces limites
afin de ne pas présenter ces modules comme terminés.

Le premier compte plateforme doit être un compte Supabase Auth existant avec
une adresse e-mail confirmée. Un opérateur autorisé l’ajoute une seule fois
par une opération SQL contrôlée, en remplaçant le placeholder par son adresse
vérifiée :

```sql
insert into public.platform_admins (user_id)
select id
from auth.users
where lower(email) = lower(btrim('<EMAIL_VERIFIEE>'))
  and email_confirmed_at is not null
  and not exists (select 1 from public.platform_admins)
returning user_id;
```

Vérifiez qu’une seule ligne est retournée. Ne placez jamais un mot de passe,
une clé `service_role` ou un jeton dans le dépôt, une migration ou le navigateur.
N’utilisez pas de mot de passe par défaut partagé. Après la création du compte
Auth confirmé et l’attribution de son rôle, l’administrateur demande un lien
unique sur `/mot-de-passe-oublie`, puis choisit son mot de passe personnel sur
`/nouveau-mot-de-passe` avant sa première connexion.
