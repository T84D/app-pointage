import 'package:app_pointage/domain/entities/attendance_record.dart';
import 'package:app_pointage/domain/entities/attendance_session.dart';
import 'package:app_pointage/domain/entities/attendance_status.dart';
import 'package:app_pointage/features/attendance/application/attendance_providers.dart';
import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CSV preserves separators and quotes in historical snapshots', () {
    final time = DateTime.utc(2026, 12, 16, 8);
    final session = AttendanceSession(
      id: 1,
      classId: 2,
      date: time,
      startedAtUtc: time,
      className: '6e; "A"',
    );
    final row = AttendanceRecord(
      id: 3,
      studentId: 4,
      sessionId: 1,
      status: AttendanceStatus.present,
      lastName: 'Nom; composé',
      firstName: 'Alex "Lou"',
      checkedAtUtc: time,
    );
    final csv = attendanceCsv(session, [row]);
    final decoded = const CsvToListConverter(
      fieldDelimiter: ';',
      shouldParseNumbers: false,
    ).convert(csv);
    expect(decoded[1][0], '6e; "A"');
    expect(decoded[1][4], 'Nom; composé');
    expect(decoded[1][5], 'Alex "Lou"');
    expect(decoded[1][7], 'present');
  });
}
