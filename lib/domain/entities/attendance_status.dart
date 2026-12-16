enum AttendanceStatus {
  unmarked,
  present,
  absent,
  late,
  excused;

  String get databaseValue => switch (this) {
    AttendanceStatus.unmarked => 'unmarked',
    AttendanceStatus.present => 'present',
    AttendanceStatus.absent => 'absent',
    AttendanceStatus.late => 'late',
    AttendanceStatus.excused => 'excused',
  };

  static AttendanceStatus fromDatabase(String value) => AttendanceStatus.values
      .singleWhere((status) => status.databaseValue == value);
}
