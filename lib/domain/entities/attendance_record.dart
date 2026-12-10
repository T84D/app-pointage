import 'attendance_status.dart';

class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.sessionId,
    required this.status,
    this.checkedAtUtc,
  });

  final int? id;
  final int studentId;
  final int sessionId;
  final AttendanceStatus status;
  final DateTime? checkedAtUtc;
}
