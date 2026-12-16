import 'dart:convert';

import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'csv_import_models.dart';

class StudentCsvParser {
  const StudentCsvParser();

  List<String> headers(List<int> bytes) => _readRecords(bytes).first.fields;

  CsvColumnMapping? legacyMapping(List<String> header) {
    final normalized = header.map((field) => field.toLowerCase()).toList();
    if (normalized.length == 2 &&
        normalized[0] == 'nom' &&
        normalized[1] == 'prenom') {
      return const CsvColumnMapping(lastName: 0, firstName: 1);
    }
    if (normalized.length == 3 &&
        normalized[0] == 'nom' &&
        normalized[1] == 'prenom' &&
        normalized[2] == 'identifiant') {
      return const CsvColumnMapping(lastName: 0, firstName: 1, externalId: 2);
    }
    return null;
  }

  List<_Record> _readRecords(List<int> bytes) {
    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const ImportException(ImportFailure.invalidUtf8);
    }
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    final records = _records(text);
    if (records.isEmpty) {
      throw const ImportException(ImportFailure.invalidHeader);
    }
    return records;
  }

  List<CsvStudentRow> parse(List<int> bytes, {CsvColumnMapping? mapping}) {
    final records = _readRecords(bytes);
    final header = records.first.fields;
    mapping ??= legacyMapping(header);
    if (mapping == null) {
      throw const ImportException(ImportFailure.invalidHeader);
    }
    if (!mapping.isValidFor(header.length)) {
      throw const ImportException(ImportFailure.invalidMapping);
    }
    final result = <CsvStudentRow>[];
    for (final record in records.skip(1)) {
      if (record.emptyLine) continue;
      final fields = record.fields;
      if (fields.length != header.length) {
        result.add(
          CsvStudentRow(
            line: record.line,
            lastName: '',
            firstName: '',
            externalId: null,
            errors: const ['Nombre de colonnes incorrect.'],
          ),
        );
        continue;
      }
      var lastName = '';
      var firstName = '';
      final errors = <String>[];
      final indexes = [
        mapping.lastName,
        mapping.firstName,
        mapping.fullName,
        mapping.externalId,
        mapping.className,
      ].whereType<int>();
      if (indexes.any((index) => fields[index].contains('\u0000'))) {
        errors.add('Caractère nul interdit dans les champs.');
      }
      if (mapping.fullName != null) {
        final parts = fields[mapping.fullName!]
            .trim()
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .toList();
        var boundary = 0;
        while (boundary < parts.length &&
            parts[boundary] == parts[boundary].toUpperCase() &&
            parts[boundary] != parts[boundary].toLowerCase()) {
          boundary++;
        }
        if (boundary == 0 || boundary == parts.length) {
          errors.add(
            'Nom complet ambigu : utilisez des colonnes nom et prénom séparées.',
          );
        } else {
          lastName = parts.take(boundary).join(' ');
          firstName = parts.skip(boundary).join(' ');
        }
      } else {
        lastName = fields[mapping.lastName!].trim();
        firstName = fields[mapping.firstName!].trim();
      }
      lastName = unorm.nfc(lastName);
      firstName = unorm.nfc(firstName);
      final id = mapping.externalId == null
          ? ''
          : fields[mapping.externalId!].trim();
      final className = mapping.className == null
          ? null
          : unorm.nfc(
              fields[mapping.className!].trim().replaceAll(RegExp(r'\s+'), ' '),
            );
      if (className != null &&
          (className.isEmpty || className.runes.length > 100)) {
        errors.add('Classe obligatoire, limitée à 100 caractères.');
      }
      if (lastName.isEmpty || lastName.runes.length > 100) {
        errors.add('Nom obligatoire, limité à 100 caractères.');
      }
      if (firstName.isEmpty || firstName.runes.length > 100) {
        errors.add('Prénom obligatoire, limité à 100 caractères.');
      }
      result.add(
        CsvStudentRow(
          line: record.line,
          lastName: lastName,
          firstName: firstName,
          externalId: id.isEmpty ? null : id,
          errors: errors,
          className: className,
        ),
      );
    }
    return result;
  }

  // The CSV package does not expose physical line positions and accepts
  // quotes in unquoted fields; keep both validation and positions here.
  List<_Record> _records(String text) {
    final records = <_Record>[];
    var fields = <String>[];
    var field = StringBuffer();
    var line = 1;
    var startLine = 1;
    var quoted = false;
    var closed = false;
    var fieldStarted = false;
    var content = false;

    void finishRecord() {
      fields.add(field.toString());
      records.add(_Record(startLine, fields, !content));
      fields = [];
      field = StringBuffer();
      fieldStarted = false;
      closed = false;
      content = false;
    }

    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (quoted) {
        if (char == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            quoted = false;
            closed = true;
          }
        } else {
          if (char == '\r' && (i + 1 >= text.length || text[i + 1] != '\n')) {
            throw ImportException(ImportFailure.invalidCsv, line);
          }
          field.write(char);
          if (char == '\n') line++;
        }
        continue;
      }
      if (char == ';') {
        fields.add(field.toString());
        field = StringBuffer();
        fieldStarted = false;
        closed = false;
        content = true;
      } else if (char == '\n' || char == '\r') {
        if (char == '\r') {
          if (i + 1 >= text.length || text[i + 1] != '\n') {
            throw ImportException(ImportFailure.invalidCsv, line);
          }
          i++;
        }
        finishRecord();
        line++;
        startLine = line;
      } else if (char == '"') {
        if (fieldStarted || closed) {
          throw ImportException(ImportFailure.invalidCsv, line);
        }
        quoted = true;
        fieldStarted = true;
        content = true;
      } else {
        if (closed) throw ImportException(ImportFailure.invalidCsv, line);
        field.write(char);
        fieldStarted = true;
        if (char.trim().isNotEmpty) content = true;
      }
    }
    if (quoted) throw ImportException(ImportFailure.invalidCsv, startLine);
    if (fieldStarted || fields.isNotEmpty || content) finishRecord();
    return records;
  }
}

class _Record {
  const _Record(this.line, this.fields, this.emptyLine);
  final int line;
  final List<String> fields;
  final bool emptyLine;
}
