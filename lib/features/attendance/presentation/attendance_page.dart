import 'package:material_ui/material_ui.dart';

import '../../../presentation/widgets/feature_placeholder.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholder(
      title: 'Pointage des présences',
      description: 'Lancez une session, marquez les présences et pointez toute la classe.',
      icon: Icons.how_to_reg_outlined,
    );
  }
}
