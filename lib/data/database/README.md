# Base SQLite

`app_database.dart` est le point d’entrée Drift. Le fichier SQLite est créé dans le répertoire de données de l’utilisateur avec le nom `app_pointage`. Les clés étrangères sont activées à chaque ouverture.

Les quatre tables, index et contraintes de colonnes sont déclarés dans `tables.dart`. Les règles inter-tables exprimables en SQL sont installées comme déclencheurs dans `triggers.dart`. Le schéma SQL lisible est maintenu dans [`../../../docs/sqlite-schema.sql`](../../../docs/sqlite-schema.sql).

SQLite garantit l’unicité de `name_key`, mais ne sait pas calculer la normalisation Unicode NFC et le case-folding complet. Le dépôt des classes et l’import utilisent une même normalisation. Les anciennes clés sont conservées ; les écritures vérifient les noms actifs existants et l’import refuse une correspondance ambiguë sans modifier les classes concernées. Les contraintes temporelles imposent une forme ISO-8601 UTC et sa parseabilité SQLite ; la validation stricte des dates calendaires reste à la charge de la couche applicative.

La version initiale est `1`. Toute évolution ultérieure doit incrémenter `schemaVersion`, ajouter une migration explicite, maintenir les déclencheurs et mettre à jour le snapshot Drift correspondant.

Commandes de génération :

```powershell
dart run build_runner build --delete-conflicting-outputs
dart run drift_dev make-migrations
```

Le code généré et les snapshots de schéma sont des fichiers suivis par Git. Ne jamais commiter la base SQLite locale.
