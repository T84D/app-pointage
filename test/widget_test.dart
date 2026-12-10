import 'package:app_pointage/presentation/app/pointage_app.dart';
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
}
