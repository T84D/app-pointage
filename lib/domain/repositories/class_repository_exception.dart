enum ClassRepositoryFailure {
  invalidClass,
  invalidName,
  invalidDescription,
  nameAlreadyExists,
  classNotFound,
  classAlreadyArchived,
  classAlreadyActive,
  classHasOpenSession,
  classHasStudents,
  classHasSessions,
  classHasReferences,
}

class ClassRepositoryException implements Exception {
  const ClassRepositoryException(this.failure);

  final ClassRepositoryFailure failure;
}
