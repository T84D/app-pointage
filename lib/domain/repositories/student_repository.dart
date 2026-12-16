import '../entities/student.dart';

abstract interface class StudentRepository {
  Future<List<Student>> getStudents({
    required int classId,
    bool archived = false,
    String? search,
  });

  Future<void> createStudent(Student student);

  Future<void> updateStudent({
    required int id,
    required String lastName,
    required String firstName,
    String? externalId,
    String? dateOfBirth,
    String? address,
    String? postalCode,
    String? city,
    String? phone,
    String? email,
    String? status,
  });

  Future<void> archiveStudent(int id);

  Future<void> restoreStudent(int id);

  Future<void> transferStudent(int id, int targetClassId);

  Future<void> deleteStudent(int id);
}
