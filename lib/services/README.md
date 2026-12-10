# Services

Les services exposent les dépendances de plateforme derrière de petits contrats, par exemple l’horloge (`core/clock.dart`) et la sélection de fichiers. Les règles métier restent dans `domain/`; les widgets ne lisent pas directement l’heure système ou le système de fichiers.
