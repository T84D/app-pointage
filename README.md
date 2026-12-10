# Application de pointage

Application de pointage en PHP, avec stockage local SQLite sur la branche applicative en cours. Le dépôt est actuellement en transition : `main` contient encore le prototype à la racine, tandis que `feature/application-pointage-hors-ligne` ajoute l'application et son stockage local. Les fichiers ne sont pas déplacés dans cette modification pour préserver les chemins existants.

## Installation locale

Prérequis : PHP 8.1 ou supérieur. L'extension PDO SQLite est nécessaire pour les fonctionnalités de stockage de la branche applicative.

```bash
git clone https://github.com/T84D/app-pointage.git
cd app-pointage
php -S 127.0.0.1:8080
```

Ouvrir ensuite `http://127.0.0.1:8080/test.php`. Vérifier l'extension SQLite avec `php -m | grep -i sqlite`. Les données locales sont créées dans `data/` et ne doivent pas être commitées. Faire une sauvegarde séparée des données à conserver.

## Organisation cible

Les fichiers applicatifs historiques restent à la racine jusqu'à une migration dédiée. Pour les nouveaux développements, viser cette séparation :

```text
app/                 Code applicatif (public/, src/, tests/)
infra/               Déploiement et configuration d'infrastructure
scripts/             Scripts d'installation, maintenance et déploiement
docs/                Documentation technique et décisions
.github/             Workflows CI et modèles GitHub
data/                Données locales (ignorées par Git)
```

La migration des fichiers PHP existants vers `app/` doit être faite dans une PR distincte, avec mise à jour des chemins de lancement et vérification du déploiement.

## Collaboration

- Le responsable du dépôt prend en charge l'installation, la configuration, les scripts, l'infrastructure, la documentation, le déploiement et la CI/CD (`setup/*`).
- Le collaborateur prend en charge les fonctionnalités, l'interface et les corrections de bugs (`feature/*`).
- Chaque changement est isolé dans une branche et une PR ciblée ; éviter de modifier simultanément les mêmes fichiers et se coordonner lorsqu'un changement applicatif touche le README ou la configuration.
- `main` est la branche de référence : aucune modification directe, fusion uniquement après revue et vérifications CI.

## Workflow Git

1. Partir de `main` à jour : `git switch main && git pull --ff-only`.
2. Créer une branche selon le sujet : `git switch -c feature/<ticket>-<sujet>` ou `git switch -c setup/<ticket>-<sujet>`.
3. Commiter des changements limités, puis pousser : `git push -u origin <branche>`.
4. Ouvrir une Pull Request vers `main`, décrire le changement, lier l'issue et vérifier la CI.
5. Demander une revue à l'autre personne, traiter les retours, puis fusionner la PR approuvée. Supprimer la branche après fusion.

Les règles de protection GitHub de `main` doivent aussi être activées dans **Settings → Branches** : interdire les pushes directs, exiger une Pull Request et au moins une approbation, et exiger le succès du contrôle `Lint PHP`. Tant que ces règles ne sont pas activées, les consignes restent conventionnelles et ne sont pas imposées par GitHub.

Voir [CONTRIBUTING.md](CONTRIBUTING.md) pour les conventions de commits et de revue.
