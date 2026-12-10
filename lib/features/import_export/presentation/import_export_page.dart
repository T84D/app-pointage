import 'package:flutter/material.dart';

import '../../../presentation/widgets/feature_placeholder.dart';

class ImportExportPage extends StatelessWidget {
  const ImportExportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholder(
      title: 'Import et export CSV',
      description: 'Importez une liste d’élèves ou exportez les données de présence.',
      icon: Icons.swap_vert,
    );
  }
}
