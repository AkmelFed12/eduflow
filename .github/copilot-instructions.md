# Directives du projet

## Architecture et code

- Utilise les React Server Components par défaut; ajoute `"use client"` seulement lorsqu’une interaction ou un hook navigateur est nécessaire.
- Garde TypeScript strict et valide les entrées des API et Server Actions avec Zod.
- Suis les conventions et les composants déjà présents avant d’ajouter une abstraction.
- Gère explicitement les erreurs réseau et serveur; n’ajoute pas de valeurs de repli qui masquent un échec.

## Interface

- Construis d’abord pour les petits écrans et vérifie aussi l’affichage bureau.
- Préserve le système de styles actuel; n’introduis pas un second système CSS pour une petite modification.
- Assure la navigation clavier, le focus visible, les libellés accessibles et le respect de `prefers-reduced-motion`.

## Sécurité et Supabase

- N’expose jamais `SUPABASE_SERVICE_ROLE_KEY` côté client.
- Vérifie l’autorisation côté serveur et dans la base de données; ne considère pas l’interface comme une frontière de sécurité.
- Garde les migrations additives et versionnées dans `supabase/migrations/`.

## Modifications

- Lis assez de contexte pour préserver les comportements et les contrôles de sécurité concernés.
- Fais des changements ciblés et lance les vérifications existantes adaptées aux fichiers modifiés.
- Ne modifie pas les données ni les services de production sans autorisation explicite.
