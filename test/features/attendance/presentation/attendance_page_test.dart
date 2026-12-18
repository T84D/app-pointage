import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/data/repositories/drift_attendance_repository.dart';
import 'package:app_pointage/domain/entities/attendance_status.dart';
import 'package:app_pointage/features/attendance/application/attendance_providers.dart';
import 'package:app_pointage/features/attendance/presentation/attendance_page.dart';
import 'package:app_pointage/features/import_export/presentation/import_export_page.dart';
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

  Future<void> openPage(
    WidgetTester tester, {
    Future<bool> Function(String)? save,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          if (save != null) saveAttendanceCsvProvider.overrideWithValue(save),
        ],
        child: const MaterialApp(home: Scaffold(body: AttendancePage())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6e A').last);
    await tester.pumpAndSettle();
  }

  testWidgets('starts, confirms replacement, closes and exports', (
    tester,
  ) async {
    String? exported;
    await openPage(
      tester,
      save: (csv) async {
        exported = csv;
        return true;
      },
    );
    expect(find.text('1 élève(s) actif(s)'), findsOneWidget);
    await tester.tap(find.text('Démarrer l’appel'));
    await tester.pumpAndSettle();
    expect(find.text('Martin Alex'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<AttendanceStatus>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retard').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tous présents'));
    await tester.pumpAndSettle();
    expect(find.text('Remplacer les statuts ?'), findsOneWidget);
    await tester.tap(find.text('Retour'));
    await tester.pumpAndSettle();
    final session = (await repository.getOpenSession(classId))!;
    expect(
      (await repository.getSessionAttendances(session.id!)).single.status,
      AttendanceStatus.late,
    );
    await tester.tap(find.text('Tous présents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remplacer'));
    await tester.pumpAndSettle();
    expect(
      (await repository.getSessionAttendances(session.id!)).single.status,
      AttendanceStatus.present,
    );
    await tester.tap(find.text('Terminer l’appel'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cette action est définitive.'), findsOneWidget);
    await tester.tap(find.text('Terminer'));
    await tester.pumpAndSettle();
    expect(await repository.getOpenSession(classId), isNull);
    await tester.tap(find.text('Exporter CSV'));
    await tester.pumpAndSettle();
    expect(exported, contains('Martin;Alex'));
  });

  testWidgets('resumes an open session on a compact window', (tester) async {
    final session = await repository.startSession(
      classId: classId,
      date: DateTime(2026, 12, 16),
      startedAtUtc: DateTime.utc(2026, 12, 16, 8),
    );
    await repository.setStatus(
      sessionId: session.id!,
      studentId: studentId,
      status: AttendanceStatus.excused,
      checkedAtUtc: DateTime.utc(2026, 12, 16, 8, 1),
    );
    await tester.binding.setSurfaceSize(const Size(640, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await openPage(tester);
    await tester.scrollUntilVisible(
      find.text('Martin Alex'),
      150,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('attendance-session-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Martin Alex'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exports closed sessions later without an history screen', (
    tester,
  ) async {
    final session = await repository.startSession(
      classId: classId,
      date: DateTime(2026, 12, 16),
      startedAtUtc: DateTime.utc(2026, 12, 16, 8),
    );
    await repository.closeSession(
      sessionId: session.id!,
      closedAtUtc: DateTime.utc(2026, 12, 16, 9),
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
        child: const MaterialApp(home: Scaffold(body: ImportExportPage())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exporter toutes les présences'));
    await tester.pumpAndSettle();
    expect(exported, contains('Martin;Alex'));
    expect(exported, contains('absent'));
    expect(find.text('Export des présences enregistré.'), findsOneWidget);
  });

  testWidgets('reports SQLite failures when starting an attendance', (
    tester,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);
    await db.customStatement('''
      CREATE TRIGGER reject_attendance BEFORE INSERT ON AttendanceSessions
      BEGIN SELECT RAISE(ABORT, 'database error'); END
    ''');
    await openPage(tester);
    await tester.tap(find.text('Démarrer l’appel'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Une erreur est survenue. La modification n’a pas été enregistrée.',
      ),
      findsOneWidget,
    );
    expect(errors, isNotEmpty);
    expect(await repository.getOpenSession(classId), isNull);
  });
}
