import 'attendance_status.dart';

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.sessionId,
    required this.status,
    required this.lastName,
    required this.firstName,
    this.externalId,
    this.checkedAtUtc,
  });

  final int? id;
  final int studentId;
  final int sessionId;
  final AttendanceStatus status;
  final String lastName;
  final String firstName;
  final String? externalId;
  final DateTime? checkedAtUtc;
}
