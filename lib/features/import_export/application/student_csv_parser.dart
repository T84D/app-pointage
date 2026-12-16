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
    final delimiter = _detectDelimiter(text);
    final records = _records(text, delimiter);
    if (records.isEmpty) {
      throw const ImportException(ImportFailure.invalidHeader);
    }
    final header =
        records.first.fields.map((field) => field.trim().toUpperCase()).toList();
    const expectedHeader = [
      'NOM',
      'PRENOM',
      'DATE NAISSANCE M',
      'ADRESSE M',
      'CODE POSTAL M',
      'VILLE M',
      'TEL M',
      'MEL M',
      'STATUT M M',
      'CLASSE M',
    ];
    if (header.length != expectedHeader.length ||
        !expectedHeader.asMap().entries.every(
          (entry) => header[entry.key] == entry.value,
        )) {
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
            dateOfBirth: null,
            address: null,
            postalCode: null,
            city: null,
            phone: null,
            email: null,
            status: null,
            className: '',
            errors: const ['Nombre de colonnes incorrect.']));
        continue;
      }
      final lastName = unorm.nfc(fields[0].trim());
      final firstName = unorm.nfc(fields[1].trim());
      final dateOfBirth = _date(fields[2].trim());
      final address = fields[3].trim();
      final postalCode = fields[4].trim();
      final city = fields[5].trim();
      final phone = fields[6].trim();
      final email = fields[7].trim();
      final status = fields[8].trim();
      final className = unorm
          .nfc(fields[9].trim().replaceAll(RegExp(r'\s+'), ' '));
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
      if (className.isEmpty || className.runes.length > 100) {
        errors.add('Classe obligatoire, limitée à 100 caractères.');
      }
      if (fields[2].trim().isNotEmpty && dateOfBirth == null) {
        errors.add('Date de naissance invalide (utilisez JJ/MM/AAAA ou AAAA-MM-JJ).');
      }
      if (address.runes.length > 500) {
        errors.add('Adresse limitée à 500 caractères.');
      }
      if (postalCode.runes.length > 20) {
        errors.add('Code postal limité à 20 caractères.');
      }
      if (city.runes.length > 100) errors.add('Ville limitée à 100 caractères.');
      if (phone.runes.length > 50) errors.add('Téléphone limité à 50 caractères.');
      if (email.runes.length > 254) errors.add('E-mail limité à 254 caractères.');
      if (status.runes.length > 100) errors.add('Statut limité à 100 caractères.');
      result.add(CsvStudentRow(
          line: record.line,
          lastName: lastName,
          firstName: firstName,
          dateOfBirth: dateOfBirth,
          address: _nullable(address),
          postalCode: _nullable(postalCode),
          city: _nullable(city),
          phone: _nullable(phone),
          email: _nullable(email),
          status: _nullable(status),
          className: className,
          errors: errors));
    }
    return result;
  }

  String? _nullable(String value) => value.isEmpty ? null : value;

  String? _date(String value) {
    if (value.isEmpty) return null;
    final match = RegExp(r'^(\d{1,2})([/.-])(\d{1,2})\2(\d{4})$')
            .firstMatch(value) ??
        RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) return null;
    final isIso = value.contains('-') && match.group(1)!.length == 4;
    final year = int.parse(isIso ? match[1]! : match[4]!);
    final month = int.parse(isIso ? match[2]! : match[3]!);
    final day = int.parse(isIso ? match[3]! : match[1]!);
    final date = DateTime.utc(year, month, day);
    if (date.year != year || date.month != month || date.day != day) return null;
    return '${year.toString().padLeft(4, '0')}-'
        '${month.toString().padLeft(2, '0')}-'
        '${day.toString().padLeft(2, '0')}';
  }

  String _detectDelimiter(String text) {
    final firstLine = text.split(RegExp(r'\r\n|\n|\r')).first;
    var commas = 0;
    var semicolons = 0;
    var quoted = false;
    for (var i = 0; i < firstLine.length; i++) {
      final char = firstLine[i];
      if (char == '"') {
        if (quoted && i + 1 < firstLine.length && firstLine[i + 1] == '"') {
          i++;
        } else {
          quoted = !quoted;
        }
      } else if (!quoted && char == ',') {
        commas++;
      } else if (!quoted && char == ';') {
        semicolons++;
      }
    }
    return commas > semicolons ? ',' : ';';
  }

  // The CSV package does not expose physical line positions and accepts
  // quotes in unquoted fields; keep both validation and positions here.
  List<_Record> _records(String text, String delimiter) {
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
            throw ImportException(ImportFailure.invalidCsv, line: line);
          }
          field.write(char);
          if (char == '\n') line++;
        }
        continue;
      }
      if (char == delimiter) {
        fields.add(field.toString());
        field = StringBuffer();
        fieldStarted = false;
        closed = false;
        content = true;
      } else if (char == '\n' || char == '\r') {
        if (char == '\r') {
          if (i + 1 >= text.length || text[i + 1] != '\n') {
            throw ImportException(ImportFailure.invalidCsv, line: line);
          }
          i++;
        }
        finishRecord();
        line++;
        startLine = line;
      } else if (char == '"') {
        if (fieldStarted || closed) {
          throw ImportException(ImportFailure.invalidCsv, line: line);
        }
        quoted = true;
        fieldStarted = true;
        content = true;
      } else {
        if (closed) {
          throw ImportException(ImportFailure.invalidCsv, line: line);
        }
        field.write(char);
        fieldStarted = true;
        if (char.trim().isNotEmpty) content = true;
      }
    }
    if (quoted) {
      throw ImportException(ImportFailure.invalidCsv, line: startLine);
    }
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
