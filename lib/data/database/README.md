# Base SQLite

`app_database.dart` est le point d’entrée Drift. Le fichier SQLite est créé dans le répertoire de données de l’utilisateur avec le nom `app_pointage`. Les clés étrangères sont activées à chaque ouverture.

Les quatre tables métier principales, index et contraintes de colonnes sont déclarés dans `tables.dart`. Les règles inter-tables exprimables en SQL sont installées comme déclencheurs dans `triggers.dart`. Le schéma SQL lisible est maintenu dans [`../../../docs/sqlite-schema.sql`](../../../docs/sqlite-schema.sql).

SQLite garantit l’unicité de `name_key`, mais ne sait pas calculer ni vérifier la normalisation Unicode NFC et le case-folding complet spécifiés pour cette valeur. La future couche d’écriture devra toujours calculer cette clé. Les contraintes temporelles imposent une forme ISO-8601 UTC et sa parseabilité SQLite ; la validation stricte des dates calendaires reste à la charge de la couche applicative.

La version initiale est `1`. La version `2` ajoute `StudentDetails`, pour les coordonnées et informations complémentaires des élèves, sans modifier les lignes `Students` existantes. Cette table complémentaire est gérée par SQL dans `AppDatabase` (elle n’est pas incluse dans les tables Drift générées); son DDL doit rester synchronisé avec `docs/sqlite-schema.sql`. Toute évolution ultérieure doit incrémenter `schemaVersion`, ajouter une migration explicite et maintenir les déclencheurs.

Commandes de génération :

```powershell
dart run build_runner build --delete-conflicting-outputs
dart run drift_dev make-migrations
```

Le code généré et les snapshots de schéma sont des fichiers suivis par Git. Ne jamais commiter la base SQLite locale.
