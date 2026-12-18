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
    bool replaceExisting = false,
  });

  Future<List<AttendanceRecord>> getSessionAttendances(int sessionId);

  Future<AttendanceSession?> getOpenSession(int classId);

  Future<void> closeSession({
    required int sessionId,
    required DateTime closedAtUtc,
  });

  Future<void> cancelSession(int sessionId);

  Future<List<({AttendanceSession session, List<AttendanceRecord> records})>>
  getAttendanceExport();

  Future<List<AttendanceSession>> getSessionHistory({
    int? classId,
    DateTime? from,
    DateTime? through,
  });
}
