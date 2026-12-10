# Contribuer

## Branches et périmètre

Créez une branche depuis `main` à jour pour chaque sujet :

- `feature/<ticket>-<sujet>` pour une fonctionnalité, l'interface ou un bug applicatif ;
- `setup/<ticket>-<sujet>` pour l'infrastructure, la configuration, les scripts, la CI/CD ou la documentation.

Gardez les Pull Requests petites et limitées à un seul objectif. Évitez les modifications concurrentes des mêmes fichiers ; prévenez l'autre personne si une modification touche une zone partagée (README, workflow, configuration ou fichiers de lancement).

## Conventions de commits

Utilisez le format Conventional Commits : `type: description` (ou `type(scope): description`), avec une description courte à l'impératif. Types usuels :

- `feat`: nouvelle fonctionnalité ;
- `fix`: correction applicative ;
- `docs`: documentation ;
- `chore`: maintenance ;
- `ci`: intégration continue ;
- `refactor`: restructuration sans changement fonctionnel ;
- `test`: tests.

Exemples : `feat: ajouter le pointage d'une personne`, `fix: corriger l'affichage de l'historique`, `ci: vérifier la syntaxe PHP`.

## Pull Requests et revue

1. Ouvrez une PR vers `main` depuis votre branche et utilisez le modèle fourni.
2. Expliquez le problème résolu, la solution, les impacts éventuels et les étapes de vérification ; liez l'issue concernée.
3. Vérifiez le diff, les chemins de fichiers et le résultat de la CI avant de demander une revue.
4. L'autre développeur vérifie la portée, la lisibilité, les cas limites, les risques de régression et la documentation. Pour les changements applicatifs, vérifier aussi les parcours utilisateur ; pour l'infrastructure, vérifier les impacts sur l'installation et le déploiement.
5. Répondez aux commentaires et attendez l'approbation ainsi que le succès des contrôles avant la fusion. Ne poussez pas directement sur `main`.

Dans une équipe de deux personnes, l'auteur ne s'auto-approuve pas : la revue croisée rend les décisions visibles et réduit les régressions. Les règles GitHub de protection de branche doivent exiger la PR, une approbation et le contrôle CI.

## Bonnes pratiques

- Une branche et une PR par objectif ; synchronisez régulièrement les branches longues avec `main`.
- Ne commitez ni base SQLite, ni secret, ni fichier de configuration local. Utilisez des exemples sans valeur sensible pour documenter la configuration.
- Signalez les changements de schéma, de dépendances, de configuration ou de procédure de déploiement dans la PR et la documentation.
- Faites tourner les vérifications disponibles localement et indiquez clairement ce qui n'a pas pu être testé.
- Pour limiter les conflits, partagez les changements de fichiers communs avant de commencer et préférez des commits ciblés plutôt que des reformattages globaux.
