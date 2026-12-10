import '../entities/student.dart';

abstract interface class StudentRepository {
  Future<List<Student>> getStudents({
    int? classId,
    String? search,
  });

  Future<void> saveStudent(Student student);

  Future<void> deleteStudent(int id);
}
