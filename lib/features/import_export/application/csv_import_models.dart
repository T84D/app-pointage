enum ImportFailure {
  invalidUtf8,
  invalidCsv,
  invalidHeader,
  invalidMapping,
  ambiguousDelimiter,
  classUnavailable,
  ambiguousClass,
  openSession,
  stalePreview,
  noSelection,
}

class ImportException implements Exception {
  const ImportException(this.failure, [this.line]);
  final ImportFailure failure;
  final int? line;
}

class CsvColumnDetection {
  const CsvColumnDetection(this.mapping, {required this.ambiguous});

  final CsvColumnMapping mapping;
  final bool ambiguous;
}

class CsvColumnMapping {
  const CsvColumnMapping({
    this.lastName,
    this.firstName,
    this.fullName,
    this.externalId,
    this.className,
  });

  final int? lastName;
  final int? firstName;
  final int? fullName;
  final int? externalId;
  final int? className;

  bool isValidFor(int columns) {
    final indexes = [
      lastName,
      firstName,
      fullName,
      externalId,
      className,
    ].whereType<int>().toList();
    return (fullName != null
            ? lastName == null && firstName == null
            : lastName != null && firstName != null) &&
        indexes.every((index) => index >= 0 && index < columns) &&
        indexes.toSet().length == indexes.length;
  }
}

class CsvStudentRow {
  const CsvStudentRow({
    required this.line,
    required this.lastName,
    required this.firstName,
    required this.externalId,
    required this.errors,
    this.className,
    this.rawFullName,
  });

  final int line;
  final String lastName;
  final String firstName;
  final String? externalId;
  final List<String> errors;
  final String? className;
  final String? rawFullName;
}

enum ImportRowStatus {
  valid,
  rejected,
  duplicateId,
  duplicateFileId,
  potentialDuplicate,
}

class ImportPreviewRow {
  const ImportPreviewRow(
    this.student,
    this.status,
    this.message, {
    this.targetClassId,
    this.targetClassName,
  });
  final CsvStudentRow student;
  final ImportRowStatus status;
  final String? message;
  final int? targetClassId;
  final String? targetClassName;
}

class ImportPreview {
  const ImportPreview({
    required this.classId,
    required this.rows,
    required this.mapping,
  });
  final int? classId;
  final List<ImportPreviewRow> rows;
  final CsvColumnMapping mapping;

  int count(ImportRowStatus status) =>
      rows.where((row) => row.status == status).length;
}
