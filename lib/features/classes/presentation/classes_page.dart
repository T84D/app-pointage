import 'package:flutter/material.dart';

import '../../../presentation/widgets/feature_placeholder.dart';

class ClassesPage extends StatelessWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const FeaturePlaceholder(
      title: 'Gestion des classes',
      description: 'Créez et organisez les classes de votre établissement.',
      icon: Icons.meeting_room_outlined,
    );
  }
}
