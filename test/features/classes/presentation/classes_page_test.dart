import 'dart:async';

import 'package:app_pointage/data/database/app_database.dart';
import 'package:app_pointage/data/database/app_database_provider.dart';
import 'package:app_pointage/data/repositories/drift_class_repository.dart';
import 'package:app_pointage/domain/entities/classroom.dart';
import 'package:app_pointage/features/classes/application/class_providers.dart';
import 'package:app_pointage/features/classes/presentation/classes_page.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  testWidgets('creates, archives, and restores a class', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
        child: const MaterialApp(
          home: Scaffold(body: ClassesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucune classe pour le moment.'), findsOneWidget);

    await tester.tap(find.text('Nouvelle classe'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('class-name')), '6e A');
    await tester.tap(find.text('Créer la classe'));
    await tester.pumpAndSettle();
    expect(find.text('6e A'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions pour 6e A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archiver'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-class-action')));
    await tester.pumpAndSettle();
    expect(find.text('Aucune classe pour le moment.'), findsOneWidget);

    await tester.tap(find.text('Archivées'));
    await tester.pumpAndSettle();
    expect(find.text('6e A'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions pour 6e A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restaurer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-class-action')));
    await tester.pumpAndSettle();
    expect(find.text('6e A'), findsNothing);
  });

  testWidgets('refreshes classes after leaving during creation',
      (tester) async {
    final repository = _DelayedClassRepository(database);
    final container = ProviderContainer(overrides: [
      appDatabaseProvider.overrideWithValue(database),
      classRepositoryProvider.overrideWithValue(repository),
    ]);
    final listener = container.listen(classesProvider(false), (_, _) {});
    await container.read(classesProvider(false).future);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: ClassesPage())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nouvelle classe'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('class-name')), '6e A');
    await tester.tap(find.text('Créer la classe'));
    await tester.pump();
    await repository.started.future;
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: Scaffold(body: Text('Autre page'))),
    ));
    repository.release.complete();
    await tester.pumpAndSettle();
    expect((await container.read(classesProvider(false).future)).single.name,
        '6e A');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    listener.close();
    container.dispose();
  });
}

class _DelayedClassRepository extends DriftClassRepository {
  _DelayedClassRepository(super.database);

  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<Classroom> createClass(Classroom classroom) async {
    started.complete();
    await release.future;
    return super.createClass(classroom);
  }
}
