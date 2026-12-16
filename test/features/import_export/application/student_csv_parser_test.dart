import 'dart:convert';

import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const csvHeader =
    'NOM,PRENOM,DATE NAISSANCE M,ADRESSE M,CODE POSTAL M,VILLE M,TEL M,MEL M,STATUT M M,CLASSE M';

void main() {
  const parser = StudentCsvParser();
  Matcher failure(ImportFailure failure) => throwsA(isA<ImportException>()
      .having((error) => error.failure, 'failure', failure));

  test('reads the new comma-separated format and normalizes dates', () {
    final rows = parser.parse(utf8.encode(
      '\uFEFF$csvHeader\r\n'
      '"Du,pont","A""lex",01/02/2010,1 rue A,00100,Paris,0102030405,alex@example.fr,Actif,6e A',
    ));

    expect(rows, hasLength(1));
    expect(rows.single.lastName, 'Du,pont');
    expect(rows.single.firstName, 'A"lex');
    expect(rows.single.dateOfBirth, '2010-02-01');
    expect(rows.single.address, '1 rue A');
    expect(rows.single.postalCode, '00100');
    expect(rows.single.city, 'Paris');
    expect(rows.single.phone, '0102030405');
    expect(rows.single.email, 'alex@example.fr');
    expect(rows.single.status, 'Actif');
    expect(rows.single.className, '6e A');
    expect(rows.single.errors, isEmpty);
  });

  test('accepts semicolon delimiter and empty optional values', () {
    final rows = parser.parse(utf8.encode(
      csvHeader.replaceAll(',', ';') +
          '\nMartin;Lou;;;;;;;;6e B',
    ));
    expect(rows.single.lastName, 'Martin');
    expect(rows.single.dateOfBirth, isNull);
    expect(rows.single.email, isNull);
    expect(rows.single.className, '6e B');
    expect(rows.single.errors, isEmpty);
  });

  test('rejects invalid UTF-8, headers and malformed rows', () {
    expect(() => parser.parse([0xff, 0xfe]), failure(ImportFailure.invalidUtf8));
    for (final header in ['', 'NOM,PRENOM', 'Prenom,NOM', '$csvHeader,EXTRA']) {
      expect(() => parser.parse(utf8.encode(header)),
          failure(ImportFailure.invalidHeader));
    }

    final rows = parser.parse(utf8.encode(
      '$csvHeader\n'
      'Martin,Lou,31/02/2010,,,,,,,6e A\n'
      ',,,,,,,,,\n'
      'Martin,Sam,2011-05-06,,,,,,,6e B',
    ));
    expect(rows.first.errors, contains(contains('Date de naissance invalide')));
    expect(rows[1].errors, isNotEmpty);
    expect(rows.last.errors, isEmpty);
  });

  test('rejects broken quoting and lone CR with physical line numbers', () {
    for (final content in [
      '$csvHeader\n"Martin;Lou',
      '$csvHeader\nMar"tin;Lou',
      '$csvHeader\n"A"x;Lou',
      '$csvHeader\rMartin;Lou',
    ]) {
      expect(() => parser.parse(utf8.encode(content)),
          failure(ImportFailure.invalidCsv));
    }
  });
}
