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

Les migrations de base de données seront versionnées dans
`supabase/migrations/`. Aucun schéma de production ne doit être modifié
manuellement sans migration correspondante.

## Configuration d’environnement

Les seules variables publiques prévues pour le client Supabase sont :

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_ANON_KEY`

L’exemple se trouve dans `.env.example`. Les secrets ne doivent jamais être
commités.

## Périmètre actuel

Le dépôt contient le socle visuel et technique initial. L’authentification,
les rôles, les migrations métier, les politiques RLS et les modules scolaires
ne sont pas encore implémentés.
