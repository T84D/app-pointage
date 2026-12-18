import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database_provider.dart';
import '../../../data/repositories/drift_attendance_repository.dart';
import '../../../domain/entities/attendance_record.dart';
import '../../../domain/entities/attendance_session.dart';
import '../../../domain/repositories/attendance_repository.dart';

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return DriftAttendanceRepository(ref.watch(appDatabaseProvider));
});

final openAttendanceSessionProvider = FutureProvider.autoDispose
    .family<AttendanceSession?, int>((ref, classId) {
      return ref.watch(attendanceRepositoryProvider).getOpenSession(classId);
    });

final attendanceRecordsProvider = FutureProvider.autoDispose
    .family<List<AttendanceRecord>, int>((ref, sessionId) {
      return ref
          .watch(attendanceRepositoryProvider)
          .getSessionAttendances(sessionId);
    });

final attendanceHistoryProvider =
    FutureProvider.autoDispose<List<AttendanceSession>>((ref) {
      return ref.watch(attendanceRepositoryProvider).getSessionHistory();
    });

String attendanceCsv(
  AttendanceSession session,
  List<AttendanceRecord> records,
) => attendanceCsvForSessions([(session: session, records: records)]);

String attendanceCsvForSessions(
  List<({AttendanceSession session, List<AttendanceRecord> records})> sessions,
) {
  return const ListToCsvConverter(fieldDelimiter: ';').convert([
    [
      'classe',
      'date',
      'debut_utc',
      'fin_utc',
      'nom',
      'prenom',
      'identifiant',
      'statut',
      'pointage_utc',
    ],
    for (final data in sessions)
      for (final record in data.records)
        [
          data.session.className,
          data.session.date.toIso8601String().substring(0, 10),
          data.session.startedAtUtc.toIso8601String(),
          data.session.closedAtUtc?.toIso8601String() ?? '',
          record.lastName,
          record.firstName,
          record.externalId ?? '',
          record.status.databaseValue,
          record.checkedAtUtc?.toIso8601String() ?? '',
        ],
  ]);
}

final saveAttendanceCsvProvider = Provider<Future<bool> Function(String)>((
  ref,
) {
  return (contents) async {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Exporter les présences',
      fileName: 'presences.csv',
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    if (path == null) return false;
    await File(path).writeAsBytes(utf8.encode('\ufeff$contents'), flush: true);
    return true;
  };
});
