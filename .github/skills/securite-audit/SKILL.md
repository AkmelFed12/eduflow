---
name: securite-audit
description: Audite les changements web et mobile pour détecter les failles de sécurité et les fuites de secrets.
---
# Checklist sécurité et fiabilité
Examine les changements concernés et leur contexte d'autorisation. Si Git n'est pas disponible, ne conclus pas qu'il n'y a aucun changement.
1. Recherche les secrets exposés et les clés API côté client; utilise des variables d'environnement pour les secrets.
2. Vérifie les injections, la validation stricte des entrées, l'autorisation serveur et les politiques RLS.
3. Vérifie que les erreurs réseau et serveur sont traitées explicitement.
4. Vérifie le typage et les valeurs nullables sans assouplir les protections.
5. Présente uniquement les constats confirmés avec fichier, ligne, impact et correctif. Si aucun problème n'est confirmé, indique clairement le périmètre examiné.
