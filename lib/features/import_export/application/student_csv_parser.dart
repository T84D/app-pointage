import 'dart:convert';

import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'csv_import_models.dart';

class StudentCsvParser {
  const StudentCsvParser();

  List<CsvStudentRow> parse(List<int> bytes) {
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
    final header =
        records.first.fields.map((field) => field.toLowerCase()).toList();
    final hasId = header.length == 3 && header[2] == 'identifiant';
    if ((header.length != 2 && !hasId) ||
        header[0] != 'nom' ||
        header[1] != 'prenom') {
      throw const ImportException(ImportFailure.invalidHeader);
    }
    final result = <CsvStudentRow>[];
    for (final record in records.skip(1)) {
      if (record.emptyLine) continue;
      final fields = record.fields;
      if (fields.length != header.length) {
        result.add(CsvStudentRow(
            line: record.line,
            lastName: '',
            firstName: '',
            externalId: null,
            errors: const ['Nombre de colonnes incorrect.']));
        continue;
      }
      final lastName = unorm.nfc(fields[0].trim());
      final firstName = unorm.nfc(fields[1].trim());
      final id = hasId ? fields[2].trim() : '';
      final errors = <String>[];
      if (fields.any((field) => field.contains('\u0000'))) {
        errors.add('Caractère nul interdit dans les champs.');
      }
      if (lastName.isEmpty || lastName.runes.length > 100) {
        errors.add('Nom obligatoire, limité à 100 caractères.');
      }
      if (firstName.isEmpty || firstName.runes.length > 100) {
        errors.add('Prénom obligatoire, limité à 100 caractères.');
      }
      result.add(CsvStudentRow(
          line: record.line,
          lastName: lastName,
          firstName: firstName,
          externalId: id.isEmpty ? null : id,
          errors: errors));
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
