import '../entities/classroom.dart';

abstract interface class ClassRepository {
  Future<List<Classroom>> getClasses({
    bool archived = false,
    String? search,
  });

  Future<Classroom> createClass(Classroom classroom);

  Future<void> updateClass(Classroom classroom);

  Future<void> archiveClass(int id);

  Future<void> restoreClass(int id);

  Future<void> deleteClass(int id);
}
