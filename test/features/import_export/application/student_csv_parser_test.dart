import 'dart:convert';

import 'package:app_pointage/features/import_export/application/csv_import_models.dart';
import 'package:app_pointage/features/import_export/application/student_csv_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = StudentCsvParser();
  Matcher failure(ImportFailure failure) => throwsA(
    isA<ImportException>().having((error) => error.failure, 'failure', failure),
  );

  test(
    'accepts UTF-8 BOM, LF and CRLF, quoted fields and physical line numbers',
    () {
      final rows = parser.parse(
        utf8.encode(
          '\uFEFFNOM;Prenom;IDENTIFIANT\r\n'
          '"Du;pont";"A""lex";001\n'
          '"E\u0301cole\nNord";Lou;\r\n'
          '\r\nMartin;Sam;42',
        ),
      );
      expect(rows.length, 3);
      expect(rows[0].lastName, 'Du;pont');
      expect(rows[0].firstName, 'A"lex');
      expect(rows[0].externalId, '001');
      expect(rows[1].lastName, 'École\nNord');
      expect(rows[1].externalId, isNull);
      expect(rows[2].line, 6);
    },
  );

  test('rejects invalid UTF-8 and headers without silently converting', () {
    expect(
      () => parser.parse([0xff, 0xfe]),
      failure(ImportFailure.invalidUtf8),
    );
    for (final header in ['', 'nom', 'prenom;classe', 'nom;nom;prenom']) {
      expect(
        () => parser.parse(utf8.encode(header)),
        failure(ImportFailure.invalidHeader),
      );
    }
  });

  test('detects comma-separated school exports and keeps quoted content', () {
    final bytes = utf8.encode(
      '\uFEFF"NOM Prenom",DATE NAISSANCE M,ADRESSE M,CLASSE M\n'
      '"DA SILVA Sarah Marie","01/01/2010","12, rue des Lilas","6e A"\n'
      '"COLIN Léa-Rose",,"a; b","5e B"\n'
      '"DUPONT ALEX",,,"5e B"',
    );
    final headers = parser.headers(bytes);
    final mapping = parser.automaticMapping(headers);
    expect(mapping, isNotNull);
    expect(mapping!.fullName, 0);
    expect(mapping.className, 3);
    final rows = parser.parse(bytes);
    expect(rows[0].lastName, 'DA SILVA');
    expect(rows[0].firstName, 'Sarah Marie');
    expect(rows[0].className, '6e A');
    expect(rows[1].firstName, 'Léa-Rose');
    expect(rows[2].errors.join(' '), contains('ambigu'));
    expect(rows[2].lastName, isEmpty);
    expect(rows[2].rawFullName, 'DUPONT ALEX');
  });

  test('does not guess duplicated or conflicting recognized headers', () {
    for (final header in [
      'nom;nom;prenom',
      'nom;prenom;nom prenom',
      'nom;prenom;classe;classe m',
      'nom;prenom;identifiant;identifiant',
    ]) {
      final headers = parser.headers(utf8.encode(header));
      expect(parser.detectColumns(headers).ambiguous, isTrue);
      expect(parser.automaticMapping(headers), isNull);
    }
    expect(
      () => parser.headers(utf8.encode('nom;prenom,classe')),
      failure(ImportFailure.ambiguousDelimiter),
    );
  });

  test('accepts a single full-name column and quoted multiline cells', () {
    final single = parser.parse(
      utf8.encode('NOM Prenom\nDA SILVA Sarah Marie'),
    );
    expect(single.single.lastName, 'DA SILVA');
    expect(single.single.firstName, 'Sarah Marie');
    final rows = parser.parse(
      utf8.encode(
        'nom,prenom,identifiant,autre\r\n'
        '"Du,pont",Lou,001,"ligne 1\r\nligne 2"\r\n'
        'Martin,Sam,002,"A; B"',
      ),
    );
    expect(rows.first.lastName, 'Du,pont');
    expect(rows.first.externalId, '001');
    expect(rows.last.line, 4);
    expect(rows.last.externalId, '002');
  });

  test('rejects broken quoting and lone CR, and reports invalid rows', () {
    for (final content in [
      'nom;prenom\n"Martin;Alex',
      'nom;prenom\nMar"tin;Alex',
      'nom;prenom\n"A"x;B',
      'nom;prenom\rMartin;Alex',
      'nom;prenom\n"Mar\rtin";Alex',
    ]) {
      expect(
        () => parser.parse(utf8.encode(content)),
        failure(ImportFailure.invalidCsv),
      );
    }
    final rows = parser.parse(
      utf8.encode('nom;prenom\n;A\nMartin;B;extra\n${'x' * 101};C\nA;B'),
    );
    expect(rows.map((r) => r.errors.isNotEmpty).toList(), [
      true,
      true,
      true,
      false,
    ]);
    final nul = parser.parse(utf8.encode('nom;prenom\nA\u0000B;C'));
    expect(nul.single.errors, isNotEmpty);
  });

  test(
    'maps school exports, ignoring extra fields and rejecting ambiguous names',
    () {
      final bytes = utf8.encode(
        'NOM Prenom;DATE NAISSANCE M;ADRESSE M;'
        'CODE POSTAL M;VILLE M;TEL M;MEL M;STATUT M M;CLASSE M\n'
        'LE GALL Marie-Claire;01/01/2010;adresse;12345;ville;tel;mel;statut; 6e  A \n'
        'DUPONT ALEX;;;;;;;;6e A\n'
        'Martin Alex;;;;;;;;6e A\n'
        'DURAND Luc;;;;;;;;',
      );
      final rows = parser.parse(
        bytes,
        mapping: const CsvColumnMapping(fullName: 0, className: 8),
      );
      expect(rows.first.lastName, 'LE GALL');
      expect(rows.first.firstName, 'Marie-Claire');
      expect(rows.first.className, '6e A');
      expect(rows.first.errors, isEmpty);
      expect(rows.skip(1).every((row) => row.errors.isNotEmpty), isTrue);
    },
  );

  test('maps reordered separate fields and validates mapping', () {
    final bytes = utf8.encode(
      'Classe;Prénom;Autre;Nom;ID\n'
      '6e;Lou;\u0000;Durand;42',
    );
    final rows = parser.parse(
      bytes,
      mapping: const CsvColumnMapping(
        className: 0,
        firstName: 1,
        lastName: 3,
        externalId: 4,
      ),
    );
    expect(rows.single.errors, isEmpty);
    expect(rows.single.lastName, 'Durand');
    expect(rows.single.firstName, 'Lou');
    expect(rows.single.externalId, '42');
    expect(
      () => parser.parse(
        bytes,
        mapping: const CsvColumnMapping(lastName: 1, firstName: 1),
      ),
      failure(ImportFailure.invalidMapping),
    );
  });
}
