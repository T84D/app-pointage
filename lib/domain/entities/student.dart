class Student {
  const Student({
    required this.id,
    required this.lastName,
    required this.firstName,
    required this.classId,
    this.externalId,
    this.dateOfBirth,
    this.address,
    this.postalCode,
    this.city,
    this.phone,
    this.email,
    this.status,
  });

  final int? id;
  final String lastName;
  final String firstName;
  final int classId;
  final String? externalId;
  final String? dateOfBirth;
  final String? address;
  final String? postalCode;
  final String? city;
  final String? phone;
  final String? email;
  final String? status;
}
