import 'dart:convert';

import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = StudentCsvParser();
  Matcher failure(ImportFailure failure) => throwsA(isA<ImportException>()
      .having((error) => error.failure, 'failure', failure));

  test(
      'accepts UTF-8 BOM, LF and CRLF, quoted fields and physical line numbers',
      () {
    final rows = parser.parse(utf8.encode('\uFEFFNOM;Prenom;IDENTIFIANT\r\n'
        '"Du;pont";"A""lex";001\n'
        '"E\u0301cole\nNord";Lou;\r\n'
        '\r\nMartin;Sam;42'));
    expect(rows.length, 3);
    expect(rows[0].lastName, 'Du;pont');
    expect(rows[0].firstName, 'A"lex');
    expect(rows[0].externalId, '001');
    expect(rows[1].lastName, 'École\nNord');
    expect(rows[1].externalId, isNull);
    expect(rows[2].line, 6);
  });

  test('rejects invalid UTF-8 and headers without silently converting', () {
    expect(
        () => parser.parse([0xff, 0xfe]), failure(ImportFailure.invalidUtf8));
    for (final header in [
      '',
      'prenom;nom',
      'nom;prenom;extra',
      'nom,prenom',
      'nom;prenom;identifiant;extra'
    ]) {
      expect(() => parser.parse(utf8.encode(header)),
          failure(ImportFailure.invalidHeader));
    }
  });

  test('rejects broken quoting and lone CR, and reports invalid rows', () {
    for (final content in [
      'nom;prenom\n"Martin;Alex',
      'nom;prenom\nMar"tin;Alex',
      'nom;prenom\n"A"x;B',
      'nom;prenom\rMartin;Alex',
      'nom;prenom\n"Mar\rtin";Alex',
    ]) {
      expect(() => parser.parse(utf8.encode(content)),
          failure(ImportFailure.invalidCsv));
    }
    final rows = parser.parse(
        utf8.encode('nom;prenom\n;A\nMartin;B;extra\n${'x' * 101};C\nA;B'));
    expect(rows.map((r) => r.errors.isNotEmpty).toList(),
        [true, true, true, false]);
    final nul = parser.parse(utf8.encode('nom;prenom\nA\u0000B;C'));
    expect(nul.single.errors, isNotEmpty);
  });
}
