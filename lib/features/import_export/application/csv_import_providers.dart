import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database_provider.dart';
import '../../students/application/student_providers.dart';
import 'student_csv_import.dart';
import 'student_csv_parser.dart';

class PickedCsv {
  const PickedCsv(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}

final csvFilePickerProvider = Provider<Future<PickedCsv?> Function()>((ref) {
  return () async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      withData: true,
    );
    if (result == null) return null;
    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null) {
      throw StateError('Le fichier sélectionné ne peut pas être lu.');
    }
    return PickedCsv(file.name, bytes);
  };
});

final studentCsvImportProvider = Provider<StudentCsvImport>((ref) {
  return StudentCsvImport(
    ref.watch(appDatabaseProvider),
    ref.watch(studentRepositoryProvider),
    const StudentCsvParser(),
  );
});
