# Projet de Pointage Scolaire

## Contexte

Cette application est une application de pointage scolaire développée avec Flutter Desktop.

Objectif :
- Gestion des classes
- Gestion des élèves
- Pointage des présences
- Import CSV
- Export CSV
- Fonctionnement hors ligne
- Base de données SQLite
- Compatibilité Windows

## Architecture

Respecter l'architecture du projet.

Ne pas modifier la structure globale sans justification explicite.

Éviter les dépendances inutiles.

Favoriser des composants réutilisables et maintenables.

## Workflow Git

Règles obligatoires :

- Ne jamais travailler directement sur la branche `main`.
- Ne jamais proposer de commit direct sur `main`.
- Ne jamais fusionner directement dans `main`.
- Créer une branche dédiée pour chaque tâche.

Exemples :

- feature/import-csv
- feature/export-csv
- feature/attendance-screen
- setup/database
- setup/github-actions

## Répartition du travail

Développeur 1 :
- Architecture
- SQLite
- Import/Export CSV
- CI/CD
- GitHub Actions
- Documentation

Développeur 2 :
- Interface utilisateur
- Gestion des classes
- Gestion des élèves
- Gestion des présences
- Historique des sessions

Lors de toute proposition de code, respecter cette répartition.

## Bonnes pratiques

- Produire du code clair et documenté.
- Préférer les petits commits.
- Expliquer les modifications importantes.
- Éviter les refactorings massifs non demandés.
- Conserver la compatibilité avec les fonctionnalités existantes.
- Vérifier les impacts avant toute modification.

## Base de données

Utiliser SQLite comme source de données locale.

Les données doivent rester accessibles sans connexion Internet.

## Présence

Les fonctionnalités de présence doivent toujours :

- enregistrer la date ;
- enregistrer l'heure ;
- associer la présence à une session ;
- permettre l'export CSV.

## Consigne pour Copilot

Avant toute modification importante :

1. Expliquer les changements proposés.
2. Indiquer les fichiers concernés.
3. Respecter les règles définies dans ce document.

Si une demande entre en conflit avec ces règles, signaler le conflit avant de générer le code.
