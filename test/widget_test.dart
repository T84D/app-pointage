import 'package:app_pointage/presentation/app/pointage_app.dart';
import 'package:app_pointage/presentation/app/home_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('affiche la navigation principale de l’application', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PointageApp()));

    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);
    expect(find.text('Bonjour !'), findsOneWidget);
  });

  testWidgets('permet de faire défiler l’accueil dans une petite fenêtre', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();

    final lastStep = find.text('Lancez une session de pointage');
    expect(tester.getBottomLeft(lastStep).dy, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });
}
