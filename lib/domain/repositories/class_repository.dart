import '../entities/classroom.dart';

abstract interface class ClassRepository {
  Future<List<Classroom>> getClasses({String? search});

  Future<void> saveClass(Classroom classroom);

  Future<void> deleteClass(int id);
}
