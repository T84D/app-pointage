class AttendanceSession {
  const AttendanceSession({
    required this.id,
    required this.classId,
    required this.date,
    required this.startedAtUtc,
    required this.className,
    this.closedAtUtc,
  });

  final int? id;
  final int classId;
  final DateTime date;
  final DateTime startedAtUtc;
  final String className;
  final DateTime? closedAtUtc;
  bool get isOpen => closedAtUtc == null;
}
