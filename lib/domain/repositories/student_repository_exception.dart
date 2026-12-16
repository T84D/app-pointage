enum StudentFailure {
  invalidStudent,
  invalidLastName,
  invalidFirstName,
  duplicateExternalId,
  classNotActive,
  studentNotFound,
  alreadyArchived,
  alreadyActive,
  openSession,
  hasAttendance,
  sameClass,
}

class StudentRepositoryException implements Exception {
  const StudentRepositoryException(this.failure);

  final StudentFailure failure;
}
