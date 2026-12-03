---
name: supabase-docker-ops
description: Applique les migrations Supabase et vérifie les politiques RLS sans toucher à la production par défaut.
---
# Supabase et environnement local
1. Versionne les modifications de schéma sous `supabase/migrations/` et protège chaque table sensible par RLS.
2. Vérifie les migrations et tests dans un environnement local ou isolé; ne réinitialise pas une base contenant des données non-fixtures.
3. N'exécute aucune migration, seed ou requête destructive en production sans autorisation explicite.
4. Utilise les logs Docker uniquement si Docker est installé et le service concerné est identifié.
