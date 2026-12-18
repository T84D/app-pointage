enum AttendanceFailure {
  classNotActive,
  noStudents,
  sessionAlreadyOpen,
  sessionNotOpen,
  attendanceNotFound,
  confirmationRequired,
}

class AttendanceRepositoryException implements Exception {
  const AttendanceRepositoryException(this.failure);
  final AttendanceFailure failure;
}
