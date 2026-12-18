# Pointage scolaire

Application de bureau Flutter pour gérer les présences d’élèves, conçue pour fonctionner hors ligne sur Windows. Les données restent dans une base SQLite locale; aucune connexion, aucun compte ni service distant ne sont nécessaires.

> **État du projet :** bêta Windows 0.1.0. Les fonctionnalités prévues pour cette version sont disponibles et les suites d’analyse, de tests et de build Windows sont exécutées dans GitHub Actions.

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

Le schéma complet et ses contraintes sont dans [`docs/sqlite-schema.sql`](docs/sqlite-schema.sql). Les tables `Classes`, `Students`, `AttendanceSessions` et `Attendances` conservent les noms demandés. Les dates de session utilisent `YYYY-MM-DD`; les instants sont enregistrés en UTC et affichés en heure locale. Une session initialise une ligne de présence par élève de la classe; l’heure reste `NULL` avant le pointage. La suppression en cascade est limitée aux présences d’une session supprimée, tandis que les élèves et classes référencés par l’historique sont protégés.

La migration du schéma 1 vers 2 renforce le déclencheur protégeant les sessions clôturées, sans modifier les tables ni leurs données.

## Import et export

Depuis « CSV », choisissez un fichier UTF-8 (avec ou sans BOM). L'assistant détecte le séparateur virgule ou point-virgule et les colonnes reconnues, notamment `NOM Prenom` et `CLASSE M`. Il conserve la compatibilité avec `nom;prenom` et `nom;prenom;identifiant`, sans tenir compte de la casse ni des accents des en-têtes. Vérifiez les correspondances à l'étape 2 ; elles peuvent être corrigées si nécessaire. Les colonnes inutiles, notamment les adresses et téléphones, ne sont pas importées. Si les deux séparateurs apparaissent sans guillemets dans l'en-tête, corrigez le fichier pour lever l'ambiguïté.

Pour une colonne de nom complet, les mots initiaux en majuscules constituent le nom, les suivants le prénom : `LE GALL Marie-Claire` donne `LE GALL` et `Marie-Claire`. Les noms sans séparation identifiable, notamment entièrement en majuscules, sont rejetés : utilisez alors des colonnes séparées. Si une colonne de classe est associée, les élèves sont répartis par classe active (sans distinction de casse et après normalisation des espaces) et les classes manquantes sont créées à la confirmation, uniquement pour les lignes retenues. Une classe archivée n'est pas réactivée. Sinon, l'import utilise la classe cible sélectionnée.

Les champs contenant le séparateur, un guillemet ou une fin de ligne sont entourés de guillemets doubles, et chaque guillemet interne est doublé.

La prévisualisation indique les nombres d'élèves, de classes, de classes à créer, de doublons et de lignes invalides, ainsi que les détails de chaque ligne. Un identifiant déjà utilisé dans la classe, même par un élève archivé, est exclu. Si un identifiant est répété dans une même classe du fichier, une seule des lignes peut être sélectionnée. Les homonymes sans identifiant sont exclus par défaut et peuvent être confirmés individuellement. L'étape finale liste les classes à créer pour les lignes retenues. Les classes et les élèves ne sont enregistrés qu’après confirmation, dans une transaction ; l’import est interdit si une session est ouverte pour une classe concernée.

Dans « Pointage », sélectionnez une classe active puis démarrez ou reprenez son appel. Les modifications sont enregistrées immédiatement. « Tous présents » demande confirmation avant de remplacer un autre statut. À la clôture, les élèves non pointés deviennent absents et la session est verrouillée ; une session ouverte peut être annulée après confirmation.

Le bouton « Exporter CSV » enregistre localement la session affichée, ouverte ou juste clôturée. Depuis « CSV », « Exporter toutes les présences » permet aussi d’exporter les sessions passées, sans modifier l’historique. Ces fichiers contiennent la classe, la date, les noms, les statuts et les horodatages UTC.

## Contribution et branches

- `main` : versions stables; fusion par PR uniquement.
- `develop` : intégration des fonctionnalités terminées.
- `feature/<issue>-<sujet>` : branches de fonctionnalité, ouvertes en PR vers `develop`.
- `setup/<issue>-<sujet>` : infrastructure, CI et documentation.
- PR obligatoire, revue croisée et contrôles CI réussis avant fusion.

Les règles de protection GitHub doivent exiger une PR, au moins une approbation et le build Windows réussi. Voir [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Plan de la version bêta

1. Socle Flutter Desktop, navigation et CI Windows.
2. Schéma SQLite, migrations, dépôts et tests.
3. Gestion des classes, élèves, recherche et filtres.
4. Import CSV avec aperçu/validation et export des présences.
5. Sessions de pointage, horodatage, action « tous présents » et historique.
6. Packaging Windows portable et documentation utilisateur.

Le workflow [`Release Windows`](.github/workflows/release-windows.yml) construit et joint automatiquement `app-pointage-windows.zip` lors de la publication d’une Release GitHub.

## Interface V1

Navigation latérale « Accueil / Classes / Élèves / Pointage / Historique / CSV ». L’écran de pointage mettra la classe et la session en évidence, proposera une recherche immédiate, des statuts modifiables au clavier et l’action principale « Tous présents ». Un résumé des absences restantes précédera la clôture de session.
