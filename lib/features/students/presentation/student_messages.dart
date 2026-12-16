import 'package:material_ui/material_ui.dart';

import '../../../domain/repositories/student_repository_exception.dart';

String studentFailureMessage(StudentFailure failure) => switch (failure) {
      StudentFailure.invalidStudent =>
        'Les informations de l’élève sont invalides.',
      StudentFailure.invalidLastName =>
        'Le nom est obligatoire et limité à 100 caractères.',
      StudentFailure.invalidFirstName =>
        'Le prénom est obligatoire et limité à 100 caractères.',
      StudentFailure.invalidDateOfBirth =>
        'La date de naissance doit être une date valide au format AAAA-MM-JJ.',
      StudentFailure.invalidStudentProfile =>
        'Vérifiez la longueur des coordonnées et du statut de l’élève.',
      StudentFailure.duplicateExternalId =>
        'Cet identifiant est déjà utilisé dans cette classe, y compris par un élève archivé.',
      StudentFailure.classNotActive => 'La classe doit exister et être active.',
      StudentFailure.studentNotFound => 'Cet élève n’existe plus.',
      StudentFailure.alreadyArchived => 'Cet élève est déjà archivé.',
      StudentFailure.alreadyActive => 'Cet élève est déjà actif.',
      StudentFailure.openSession =>
        'Terminez ou annulez la session ouverte avant d’archiver ou de transférer cet élève.',
      StudentFailure.hasAttendance =>
        'Cet élève possède des pointages et ne peut pas être supprimé. Archivez-le.',
      StudentFailure.sameClass => 'Choisissez une autre classe.',
    };

String studentErrorMessage(Object error, StackTrace stack) {
  if (error is StudentRepositoryException) {
    return studentFailureMessage(error.failure);
  }
  FlutterError.reportError(FlutterErrorDetails(
    exception: error,
    stack: stack,
    library: 'gestion des élèves',
  ));
  return 'Une erreur est survenue. Veuillez réessayer.';
}
