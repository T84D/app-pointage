# Pointage scolaire

Application de bureau Flutter pour gérer les présences d’élèves, conçue pour fonctionner hors ligne sur Windows. Les données restent dans une base SQLite locale; aucune connexion, aucun compte ni service distant ne sont nécessaires.

> **État du projet :** l’application comprend la gestion hors ligne des classes et des élèves, ainsi que l’import CSV des listes de classes.

## Prérequis et lancement

- Flutter stable 3.47 ou ultérieur (Dart 3.13 ou ultérieur) avec la cible Windows activée
- Visual Studio avec la charge de travail **Desktop development with C++**

```powershell
flutter doctor
flutter create --platforms=windows .
flutter pub get
flutter run -d windows
```

Le dossier `windows/` est généré par Flutter au premier lancement et par le workflow CI avant le build. Les données SQLite seront stockées dans le répertoire de données utilisateur Windows, pas dans le dossier du projet.

## Architecture

```text
lib/
├── core/                 # erreurs, types et utilitaires partagés
├── data/
│   ├── database/         # SQLite, Drift et migrations
│   ├── datasources/      # accès local aux données
│   └── repositories/     # implémentations des contrats domain
├── domain/
│   ├── entities/         # modèles métier
│   ├── repositories/     # contrats indépendants du stockage
│   └── use_cases/        # règles et opérations métier
├── presentation/
│   ├── app/              # thème, navigation et accueil
│   └── widgets/          # composants partagés
├── features/
│   ├── classes/
│   ├── students/
│   ├── attendance/
│   ├── import_export/
│   └── history/
├── services/             # horloge, fichiers et utilitaires CSV
└── main.dart
```

Les widgets ne dépendent pas directement de SQLite. Les cas d’usage utilisent les contrats définis dans `domain/`; `data/` en fournit les implémentations. Drift apporte des requêtes typées, migrations et transactions.

## Dépendances

| Paquet | Utilisation |
| --- | --- |
| `drift`, `drift_flutter`, `sqlite3_flutter_libs` | SQLite local, requêtes typées et moteur natif |
| `flutter_riverpod` | État et injection de dépendances |
| `material_ui` | Composants Material officiels |
| `path_provider` | Répertoire local de la base |
| `csv` | Lecture et écriture CSV |
| `file_picker` | Sélection des fichiers d’import/export |
| `build_runner`, `drift_dev` | Génération du code Drift |

Après création des tables Drift, générer les fichiers avec :

```powershell
dart run build_runner build --delete-conflicting-outputs
```

## Modèle SQLite

Le schéma complet et ses contraintes sont dans [`docs/sqlite-schema.sql`](docs/sqlite-schema.sql). Les informations personnelles complémentaires des élèves sont stockées dans `StudentDetails`, reliée à `Students`; la migration de la version 1 vers la version 2 préserve les données existantes.

## Import et export

Depuis « CSV », choisissez un fichier UTF-8 (BOM accepté), séparé par des virgules ou des points-virgules. L’en-tête attendu est `NOM,PRENOM,DATE NAISSANCE M,ADRESSE M,CODE POSTAL M,VILLE M,TEL M,MEL M,STATUT M M,CLASSE M` (la casse est ignorée). Les lettres `M` font partie des noms de colonnes et ne signalent pas un champ obligatoire. Seuls `NOM`, `PRENOM` et `CLASSE M` sont requis. La date accepte `JJ/MM/AAAA` ou `AAAA-MM-JJ`.

La prévisualisation valide l’ensemble du fichier avant toute écriture. Le mode « Remplacer les classes » synchronise la liste des classes et les élèves associés; les éléments absents du fichier sont supprimés s’ils n’ont pas d’historique et archivés sinon. Le mode « Ajouter les nouvelles classes » laisse les classes déjà présentes intactes et n’ajoute que les classes absentes. Une confirmation est requise et les changements sont transactionnels. Le remplacement est bloqué si une session de pointage est ouverte.

L’export des présences sera implémenté ultérieurement.

## Contribution et branches

- `main` : versions stables; fusion par PR uniquement.
- `develop` : intégration des fonctionnalités terminées.
- `feature/<issue>-<sujet>` : branches de fonctionnalité, ouvertes en PR vers `develop`.
- `setup/<issue>-<sujet>` : infrastructure, CI et documentation.
- PR obligatoire, revue croisée et contrôles CI réussis avant fusion.

Les règles de protection GitHub doivent exiger une PR, au moins une approbation et le build Windows réussi. Voir [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Plan de développement

1. Socle Flutter Desktop, navigation et CI Windows.
2. Schéma SQLite, migrations, dépôts et tests.
3. Gestion des classes, élèves, recherche et filtres.
4. Import CSV des classes et élèves avec aperçu/validation, remplacement ou ajout des classes.
5. Sessions de pointage, export des présences, horodatage, action « tous présents » et historique.
6. Tests de parcours, packaging Windows et documentation utilisateur.

## Interface V1

Navigation latérale « Accueil / Classes / Élèves / Pointage / Historique / CSV ». L’écran de pointage mettra la classe et la session en évidence, proposera une recherche immédiate, des statuts modifiables au clavier et l’action principale « Tous présents ». Un résumé des absences restantes précédera la clôture de session.
