DURIEU Thomas et BERNARDINI Raphaël

MANUEL D’UTILISATION
APPLICATION DE POINTAGE SCOLAIRE
Version 1.0 | Windows

1. PRÉSENTATION DE L’APPLICATION

App Pointage permet aux enseignants et aux personnels éducatifs de gérer les classes, les élèves et les présences, sans connexion Internet obligatoire.

Les données sont enregistrées localement dans une base SQLite.

Fonctionnalités :
- Gestion des classes et des élèves.
- Importation de fichiers CSV.
- Pointage des présences.
- Consultation de l’historique.
- Exportation des données au format CSV.

2. INSTALLATION ET LANCEMENT

1. Télécharger le fichier ZIP de l’application.
2. Faire un clic droit sur le fichier et sélectionner « Extraire tout ».
3. Ouvrir le dossier extrait.
4. Double-cliquer sur app_pointage.exe.

Important : conserver tous les fichiers extraits dans le même dossier. L’application ne nécessite pas d’installation classique.

3. DÉCOUVERTE DE L’INTERFACE

Le menu de navigation est situé à gauche.

ACCUEIL
L’accueil présente les grandes étapes : créer une classe, ajouter ou importer des élèves, puis effectuer un pointage.
Les indications de l’accueil sont informatives et ne constituent pas des boutons interactifs.

4. GESTION DES CLASSES

Dans l’onglet « Classes », il est possible de :
- Voir les classes actives et archivées.
- Créer une classe avec un nom et, éventuellement, une description.
- Modifier une classe.
- Archiver une classe et la restaurer.
- Supprimer une classe uniquement si les règles de sécurité des données le permettent.

Pour créer une classe :
1. Ouvrir « Classes ».
2. Cliquer sur le bouton d’ajout.
3. Saisir le nom de la classe.
4. Valider.

L’archivage masque une classe des choix actifs sans effacer ses anciens relevés. Une classe ayant des élèves ou des sessions de pointage conservées ne peut pas être supprimée définitivement.

5. GESTION DES ÉLÈVES

Dans l’onglet « Élèves », il est possible de :
- Consulter et rechercher les élèves.
- Ajouter et modifier une fiche.
- Attribuer ou transférer un élève à une classe.
- Archiver, restaurer ou supprimer une fiche lorsque cela est autorisé.

Pour ajouter un élève :
1. Ouvrir « Élèves ».
2. Sélectionner une classe.
3. Cliquer sur l’ajout.
4. Saisir le nom et le prénom, ainsi qu’un identifiant si nécessaire.
5. Enregistrer.

Les relevés historiques demeurent inchangés après une modification de fiche ou un transfert.

6. IMPORTATION DES FICHIERS CSV

La section « CSV » permet d’importer des listes d’élèves dans la base locale.

Étapes :
1. Ouvrir l’onglet « CSV ».
2. Cliquer sur « Choisir un fichier CSV ».
3. Sélectionner un fichier.
4. Vérifier les colonnes détectées et corriger les correspondances si nécessaire.
5. Consulter la prévisualisation, les classes et les éventuels doublons.
6. Confirmer l’importation.

Formats pris en charge :
- Fichiers séparés par des virgules ou des points-virgules.
- Colonnes nom/prénom séparées ou nom complet.
- Colonne de classe, lorsqu’elle est présente.

Exemple :
nom;prenom;identifiant
DUPONT;Léa;001
MARTIN;Hugo;002
BERNARD;Lucas;003

Les doublons détectés ou potentiels sont signalés avant confirmation.

Limite : l’application ne fusionne pas automatiquement plusieurs fichiers CSV en une seule opération. Il faut importer les fichiers séparément.

7. POINTAGE DES PRÉSENCES

L’onglet « Pointage » permet d’effectuer l’appel.

Pour démarrer :
1. Ouvrir « Pointage ».
2. Sélectionner une classe.
3. Démarrer une nouvelle session ou reprendre une session ouverte.
4. Consulter la liste des élèves.

Statuts disponibles :
- Présent : l’élève est présent.
- Absent : l’élève est absent.
- Retard : l’élève est arrivé en retard.
- Excusé : l’absence est excusée.
- Non pointé : aucun statut n’a encore été attribué.

Chaque changement est enregistré localement avec un horodatage.

Le bouton « Tous présents » permet de marquer rapidement toute la classe comme présente. Les statuts individuels restent modifiables pendant la session.

Pour terminer :
1. Vérifier les statuts.
2. Cliquer sur « Terminer l’appel ».
3. Confirmer la clôture.

Les élèves encore non pointés sont alors considérés comme absents. Une session clôturée ne peut plus être modifiée dans la V1.

8. HISTORIQUE DES PRÉSENCES(encore en développement)

L’onglet « Historique » permet de retrouver les sessions de pointage déjà enregistrées et de consulter les informations de présence par classe et par date.

Les anciens relevés conservent les informations enregistrées au moment de l’appel.

Attention : l’historique des présences n’est pas un journal de toutes les modifications apportées aux fichiers CSV.

9. EXPORTATION CSV

L’application permet d’exporter des relevés de présence au format CSV.

1. Accéder à la fonctionnalité d’export.
2. Choisir les données de présence à exporter.
3. Sélectionner le dossier de destination.
4. Enregistrer le fichier.

Le fichier pourra être ouvert avec un tableur compatible. L’export ne modifie pas les données stockées dans SQLite.

10. FONCTIONNEMENT HORS LIGNE ET SAUVEGARDE

L’application fonctionne sans connexion Internet et conserve les informations dans une base locale SQLite.

Précautions :
- Garder les fichiers nécessaires à l’application ensemble.
- Ne pas modifier manuellement la base SQLite.
- Ne pas confondre export CSV et sauvegarde complète.
- Prévoir une copie de sécurité des données importantes.

La V1 ne synchronise pas automatiquement les données entre plusieurs ordinateurs. Une perte de l’ordinateur peut donc entraîner une perte des données locales.

11. LIMITATIONS DE LA VERSION ACTUELLE

Ne sont pas prévus dans la V1 :
- Synchronisation cloud.
- La fonctionnalité d’historique
- Comptes utilisateurs multiples.
- Fusion automatique de plusieurs CSV.
- Sauvegarde et restauration complètes depuis l’interface.
- Export PDF.
- Pointage par QR Code ou badge NFC.

12. EXEMPLE D’UTILISATION

1. Créer la classe « BTS SIO1 ».
2. Importer son fichier CSV d’élèves.
3. Ouvrir « Pointage » et sélectionner « BTS SIO1 ».
4. Choisir « Tous présents », puis corriger les absences et retards.
5. Terminer l’appel et vérifier le relevé.
6. Exporter les présences au format CSV.

CONCLUSION

App Pointage permet de préparer les listes d’élèves, d’effectuer l’appel et de conserver des relevés en local sans dépendre d’une connexion Internet.
