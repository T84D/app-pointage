enum ImportFailure {
  invalidUtf8,
  invalidCsv,
  invalidHeader,
  classUnavailable,
  openSession,
  stalePreview,
  noSelection
}

class ImportException implements Exception {
  const ImportException(this.failure, [this.line]);
  final ImportFailure failure;
  final int? line;
}

class CsvStudentRow {
  const CsvStudentRow({
    required this.line,
    required this.lastName,
    required this.firstName,
    required this.externalId,
    required this.errors,
  });

  final int line;
  final String lastName;
  final String firstName;
  final String? externalId;
  final List<String> errors;
}

enum ImportRowStatus {
  valid,
  rejected,
  duplicateId,
  duplicateFileId,
  potentialDuplicate,
}

class ImportPreviewRow {
  const ImportPreviewRow(this.student, this.status, this.message);
  final CsvStudentRow student;
  final ImportRowStatus status;
  final String? message;
}

class ImportPreview {
  const ImportPreview({required this.classId, required this.rows});
  final int classId;
  final List<ImportPreviewRow> rows;

  int count(ImportRowStatus status) =>
      rows.where((row) => row.status == status).length;
}
