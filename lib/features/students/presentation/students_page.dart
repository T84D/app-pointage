import 'package:flutter/material.dart';

import '../../../presentation/widgets/feature_placeholder.dart';

class StudentsPage extends StatelessWidget {
  const StudentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholder(
      title: 'Gestion des élèves',
      description: 'Retrouvez les élèves par classe et recherchez rapidement un nom.',
      icon: Icons.people_outline,
    );
  }
}
