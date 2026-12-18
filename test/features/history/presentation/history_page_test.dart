import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/data/repositories/drift_attendance_repository.dart';
import 'package:app_pointage/domain/entities/attendance_status.dart';
import 'package:app_pointage/features/attendance/application/attendance_providers.dart';
import 'package:app_pointage/features/history/presentation/history_page.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late DriftAttendanceRepository repository;
  late int classId;
  late int studentId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftAttendanceRepository(db);
    classId = await db
        .into(db.classes)
        .insert(
          ClassesCompanion.insert(
            name: '6e A',
            nameKey: '6e a',
            createdAtUtc: '2026-12-16T08:00:00.000Z',
          ),
        );
    studentId = await db
        .into(db.students)
        .insert(
          StudentsCompanion.insert(
            classId: classId,
            lastName: 'Martin',
            firstName: 'Alex',
            createdAtUtc: '2026-12-16T08:00:00.000Z',
          ),
        );
  });
  tearDown(() => db.close());

  testWidgets('shows the immutable roster of a closed session and exports it', (
    tester,
  ) async {
    final session = await repository.startSession(
      classId: classId,
      date: DateTime(2026, 12, 16),
      startedAtUtc: DateTime.utc(2026, 12, 16, 8),
    );
    await repository.setStatus(
      sessionId: session.id!,
      studentId: studentId,
      status: AttendanceStatus.late,
      checkedAtUtc: DateTime.utc(2026, 12, 16, 8, 5),
    );
    await repository.closeSession(
      sessionId: session.id!,
      closedAtUtc: DateTime.utc(2026, 12, 16, 9),
    );
    await (db.update(db.students)..where((s) => s.id.equals(studentId))).write(
      const StudentsCompanion(lastName: Value('Nouveau')),
    );

    String? exported;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          saveAttendanceCsvProvider.overrideWithValue((csv) async {
            exported = csv;
            return true;
          }),
        ],
        child: const MaterialApp(home: Scaffold(body: HistoryPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('6e A — 16/12/2026'), findsOneWidget);
    await tester.tap(find.text('6e A — 16/12/2026'));
    await tester.pumpAndSettle();
    expect(find.text('Martin Alex'), findsOneWidget);
    expect(find.text('Nouveau Alex'), findsNothing);
    expect(find.text('Retard'), findsOneWidget);

    await tester.tap(find.text('Exporter cette session'));
    await tester.pumpAndSettle();
    expect(exported, contains('Martin;Alex'));
    expect(exported, contains('late'));
  });

  testWidgets('does not present open sessions as history', (tester) async {
    await repository.startSession(
      classId: classId,
      date: DateTime(2026, 12, 16),
      startedAtUtc: DateTime.utc(2026, 12, 16, 8),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: Scaffold(body: HistoryPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Aucune session terminée pour le moment.'),
      findsOneWidget,
    );
  });
}
