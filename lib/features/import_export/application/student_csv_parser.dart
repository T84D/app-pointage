import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'csv_import_models.dart';

class StudentCsvParser {
  const StudentCsvParser();

  List<String> headers(List<int> bytes) => _readRecords(bytes).first.fields;

  CsvColumnDetection detectColumns(List<String> headers) {
    final normalized = headers
        .map(
          (field) => unorm
              .nfd(field.trim().toLowerCase())
              .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
              .replaceAll(RegExp(r'\s+'), ' '),
        )
        .toList();
    var ambiguous = false;
    int? find(List<String> names) {
      final matches = <int>[
        for (var i = 0; i < normalized.length; i++)
          if (names.contains(normalized[i])) i,
      ];
      if (matches.length > 1) ambiguous = true;
      return matches.length == 1 ? matches.single : null;
    }

    final lastName = find(['nom']);
    final firstName = find(['prenom']);
    final fullName = find(['nom prenom']);
    final externalId = find(['identifiant']);
    final className = find(['classe', 'classe m']);
    if (fullName != null && (lastName != null || firstName != null)) {
      ambiguous = true;
    }
    return CsvColumnDetection(
      CsvColumnMapping(
        lastName: lastName,
        firstName: firstName,
        fullName: fullName,
        externalId: externalId,
        className: className,
      ),
      ambiguous: ambiguous,
    );
  }

  CsvColumnMapping? automaticMapping(List<String> headers) {
    final detection = detectColumns(headers);
    return !detection.ambiguous && detection.mapping.isValidFor(headers.length)
        ? detection.mapping
        : null;
  }

  String _delimiter(String text) {
    var quoted = false;
    var commas = 0;
    var semicolons = 0;
    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '"') {
        if (quoted && i + 1 < text.length && text[i + 1] == '"') {
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (!quoted) {
        if (char == '\r' || char == '\n') break;
        if (char == ',') commas++;
        if (char == ';') semicolons++;
      }
    }
    if (commas > 0 && semicolons > 0) {
      throw const ImportException(ImportFailure.ambiguousDelimiter);
    }
    if (commas == 0 && semicolons == 0) {
      return ';';
    }
    return commas > 0 ? ',' : ';';
  }

  List<_Record> _readRecords(List<int> bytes) {
    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const ImportException(ImportFailure.invalidUtf8);
    }
    if (text.startsWith('\uFEFF')) text = text.substring(1);
    final records = _records(text, _delimiter(text));
    if (records.isEmpty) {
      throw const ImportException(ImportFailure.invalidHeader);
    }
    return records;
  }

  List<CsvStudentRow> parse(List<int> bytes, {CsvColumnMapping? mapping}) {
    final records = _readRecords(bytes);
    final header = records.first.fields;
    mapping ??= automaticMapping(header);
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
      String? rawFullName;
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
        rawFullName = fields[mapping.fullName!].trim();
        final parts = rawFullName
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
          rawFullName: rawFullName,
        ),
      );
    }
    return result;
  }

  // Validate quoting and keep physical line positions, which csv does not expose.
  List<_Record> _records(String text, String delimiter) {
    final records = <_Record>[];
    var line = 1;
    var startLine = 1;
    var startOffset = 0;
    var quoted = false;
    var closed = false;
    var fieldStarted = false;
    var content = false;

    void finishRecord(int endOffset) {
      final raw = text.substring(startOffset, endOffset);
      final fields = content
          ? CsvToListConverter(
              fieldDelimiter: delimiter,
              eol: '\n',
              shouldParseNumbers: false,
              allowInvalid: false,
              convertEmptyTo: '',
            ).convert<String>(raw).single
          : <String>[''];
      records.add(_Record(startLine, fields, !content));
      fieldStarted = false;
      closed = false;
      content = false;
    }

    for (var i = 0; i < text.length; i++) {
      final char = text[i];
      if (quoted) {
        if (char == '"') {
          if (i + 1 < text.length && text[i + 1] == '"') {
            i++;
          } else {
            quoted = false;
            closed = true;
          }
        } else {
          if (char == '\r' && (i + 1 >= text.length || text[i + 1] != '\n')) {
            throw ImportException(ImportFailure.invalidCsv, line);
          }
          if (char == '\n') line++;
        }
        continue;
      }
      if (char == delimiter) {
        fieldStarted = false;
        closed = false;
        content = true;
      } else if (char == '\n' || char == '\r') {
        final endOffset = i;
        if (char == '\r') {
          if (i + 1 >= text.length || text[i + 1] != '\n') {
            throw ImportException(ImportFailure.invalidCsv, line);
          }
          i++;
        }
        finishRecord(endOffset);
        line++;
        startLine = line;
        startOffset = i + 1;
      } else if (char == '"') {
        if (fieldStarted || closed) {
          throw ImportException(ImportFailure.invalidCsv, line);
        }
        quoted = true;
        fieldStarted = true;
        content = true;
      } else {
        if (closed) throw ImportException(ImportFailure.invalidCsv, line);
        fieldStarted = true;
        if (char.trim().isNotEmpty) content = true;
      }
    }
    if (quoted) throw ImportException(ImportFailure.invalidCsv, startLine);
    if (fieldStarted || content) finishRecord(text.length);
    return records;
  }
}

class _Record {
  const _Record(this.line, this.fields, this.emptyLine);
  final int line;
  final List<String> fields;
  final bool emptyLine;
}
