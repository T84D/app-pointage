class Student {
  const Student({
    required this.id,
    required this.lastName,
    required this.firstName,
    required this.classId,
    this.externalId,
  });

  final int? id;
  final String lastName;
  final String firstName;
  final int classId;
  final String? externalId;
}
