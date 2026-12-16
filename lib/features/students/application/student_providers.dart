import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database_provider.dart';
import '../../../data/repositories/drift_student_repository.dart';
import '../../../domain/entities/student.dart';
import '../../../domain/repositories/student_repository.dart';

final studentRepositoryProvider = Provider<StudentRepository>((ref) {
  return DriftStudentRepository(ref.watch(appDatabaseProvider));
});

final studentsProvider = FutureProvider.autoDispose
    .family<List<Student>, ({int classId, bool archived, String search})>(
        (ref, filter) {
  return ref.watch(studentRepositoryProvider).getStudents(
        classId: filter.classId,
        archived: filter.archived,
        search: filter.search,
      );
});
