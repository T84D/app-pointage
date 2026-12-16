import 'package:material_ui/material_ui.dart';

import '../../../presentation/widgets/feature_placeholder.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholder(
      title: 'Historique des sessions',
      description: 'Consultez les sessions précédentes et leurs feuilles de présence.',
      icon: Icons.history,
    );
  }
}
