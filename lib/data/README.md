# Couche data

Cette couche implémente les contrats de `domain/repositories/` avec SQLite/Drift. Les requêtes d’écriture composées (création de session et présences initiales, pointage de toute la classe, import CSV) doivent utiliser une transaction.

Le schéma de référence est [`../../docs/sqlite-schema.sql`](../../docs/sqlite-schema.sql). La création de la base, les migrations Drift et les adaptateurs seront ajoutés dans l’Issue de persistance.
