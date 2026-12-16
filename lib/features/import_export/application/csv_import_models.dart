enum ImportFailure {
  invalidUtf8,
  invalidCsv,
  invalidHeader,
  invalidRows,
  openSession,
  stalePreview,
}

class ImportException implements Exception {
  const ImportException(this.failure, {this.line, this.message});
  final ImportFailure failure;
  final int? line;
  final String? message;
}

class CsvStudentRow {
  const CsvStudentRow({
    required this.line,
    required this.lastName,
    required this.firstName,
    required this.dateOfBirth,
    required this.address,
    required this.postalCode,
    required this.city,
    required this.phone,
    required this.email,
    required this.status,
    required this.className,
    required this.errors,
  });

  final int line;
  final String lastName;
  final String firstName;
  final String? dateOfBirth;
  final String? address;
  final String? postalCode;
  final String? city;
  final String? phone;
  final String? email;
  final String? status;
  final String className;
  final List<String> errors;
}

enum ImportMode { replace, add }

enum ImportRowStatus {
  valid,
  rejected,
  existingClass,
}

class ImportPreviewRow {
  const ImportPreviewRow(this.student, this.status, this.message);
  final CsvStudentRow student;
  final ImportRowStatus status;
  final String? message;
}

class ImportPreview {
  const ImportPreview({
    required this.mode,
    required this.rows,
    required this.snapshot,
  });

  final ImportMode mode;
  final List<ImportPreviewRow> rows;
  final String snapshot;

  int count(ImportRowStatus status) =>
      rows.where((row) => row.status == status).length;
}
