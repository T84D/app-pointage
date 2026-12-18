import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database_provider.dart';
import '../../../data/repositories/drift_class_repository.dart';
import '../../../domain/entities/classroom.dart';
import '../../../domain/repositories/class_repository.dart';

final classRepositoryProvider = Provider<ClassRepository>((ref) {
  return DriftClassRepository(ref.watch(appDatabaseProvider));
});

final classesProvider =
    FutureProvider.family<List<Classroom>, bool>((ref, archived) {
  return ref.watch(classRepositoryProvider).getClasses(archived: archived);
});
