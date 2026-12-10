import 'dart:ui' show Size;

import 'package:app_pointage/presentation/app/pointage_app.dart';
import 'package:flutter/foundation.dart' show Key;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('affiche la navigation principale de l’application', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: PointageApp()),
    );

    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);
    expect(find.text('Bonjour !'), findsOneWidget);
  });

  testWidgets('l’accueil reste défilable sur une petite fenêtre', (tester) async {
    tester.view.physicalSize = const Size(640, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(child: PointageApp()),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('home-page-scroll-view')), findsOneWidget);
    expect(find.text('Lancez une session de pointage'), findsOneWidget);

    await tester.ensureVisible(find.text('Lancez une session de pointage'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
