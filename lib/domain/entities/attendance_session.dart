class AttendanceSession {
  const AttendanceSession({
    required this.id,
    required this.classId,
    required this.date,
    required this.startedAtUtc,
  });

  final int? id;
  final int classId;
  final DateTime date;
  final DateTime startedAtUtc;
}
