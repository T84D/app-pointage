# Contribuer

## Organisation du travail

- Le Développeur 1 prend en charge le socle, SQLite/migrations, import-export CSV, packaging Windows, GitHub Actions et documentation.
- Le Développeur 2 prend en charge l’interface, les écrans et les parcours métier (classes, élèves, présences et historique).
- Les contrats de domaine et changements de schéma se coordonnent entre les deux développeurs avant implémentation.

## Branches et Pull Requests

1. Créez une branche depuis `develop` à jour : `feature/<issue>-<sujet>` ou `setup/<issue>-<sujet>`.
2. Gardez une branche et une PR par objectif. Liez l’Issue avec `Closes #<numéro>`.
3. Ouvrez la PR vers `develop`; seules les versions intégrées et vérifiées passent ensuite de `develop` vers `main`.
4. Une approbation de l’autre développeur et les contrôles CI réussis sont requis avant fusion.
5. Aucun push direct vers `main`; ne fusionnez pas de base SQLite ni de données d’élèves.

Les paramètres de protection doivent interdire les pushes directs et exiger PR, revue croisée et CI verte pour `main`. `develop` doit également recevoir les fonctionnalités via PR.

## Conventions

- Commits Conventional Commits : `feat:`, `fix:`, `docs:`, `ci:`, `test:`, `refactor:`, `chore:`.
- Noms de branches en minuscules, avec l’Issue et un sujet court.
- L’interface appelle les cas d’usage du domaine; elle n’accède pas directement à SQLite.
- Toute opération de pointage en lot ou d’import doit être atomique et couverte par un test.
- Les instants sont stockés en UTC; l’affichage est local. Ne jamais inclure de données personnelles dans les fixtures publiques.

## Vérifications locales

```powershell
dart format .
flutter analyze
flutter test
flutter build windows --release
```

Après génération initiale de la cible Windows, son dossier `windows/` est versionné dans le dépôt. Les bases SQLite locales, fichiers générés, secrets et fichiers d’environnement ne sont pas à commiter.
