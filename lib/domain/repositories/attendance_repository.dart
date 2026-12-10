import '../entities/attendance_record.dart';
import '../entities/attendance_session.dart';
import '../entities/attendance_status.dart';

abstract interface class AttendanceRepository {
  Future<AttendanceSession> startSession({
    required int classId,
    required DateTime date,
    required DateTime startedAtUtc,
  });

  Future<void> setStatus({
    required int studentId,
    required int sessionId,
    required AttendanceStatus status,
    required DateTime checkedAtUtc,
  });

  Future<void> markSessionPresent({
    required int sessionId,
    required DateTime checkedAtUtc,
  });

  Future<List<AttendanceRecord>> getSessionAttendances(int sessionId);

  Future<List<AttendanceSession>> getSessionHistory({
    int? classId,
    DateTime? from,
    DateTime? through,
  });
}
