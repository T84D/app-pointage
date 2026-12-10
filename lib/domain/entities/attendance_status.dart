enum AttendanceStatus {
  present,
  absent,
  late,
  excused;

  String get databaseValue => switch (this) {
        AttendanceStatus.present => 'present',
        AttendanceStatus.absent => 'absent',
        AttendanceStatus.late => 'retard',
        AttendanceStatus.excused => 'excuse',
      };
}
