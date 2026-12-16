import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/name_normalization.dart';

import '../../classes/application/class_providers.dart';
import '../../students/application/student_providers.dart';
import '../../students/presentation/student_messages.dart';
import '../../../domain/repositories/student_repository_exception.dart';
import '../application/csv_import_models.dart';
import '../application/csv_import_providers.dart';
import '../application/student_csv_parser.dart';
import 'csv_mapping_dialog.dart';

class ImportExportPage extends ConsumerStatefulWidget {
  const ImportExportPage({super.key});

  @override
  ConsumerState<ImportExportPage> createState() => _ImportExportPageState();
}

class _ImportExportPageState extends ConsumerState<ImportExportPage> {
  int? _classId;
  PickedCsv? _file;
  ImportPreview? _preview;
  final _selected = <int>{};
  bool _busy = false;
  String? _message;

  @override
  Widget build(BuildContext context) {
    final classes = ref.watch(classesProvider(false));
    return Padding(
      padding: const EdgeInsets.all(24),
      child: classes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Impossible de charger les classes.'),
              TextButton(
                onPressed: () => ref.invalidate(classesProvider(false)),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: (items) {
          final selectedClass =
              items.where((c) => c.id == _classId).firstOrNull ??
              items.firstOrNull;
          final preview = _preview?.classId == selectedClass?.id
              ? _preview
              : null;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Importer des élèves',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              if (selectedClass != null)
                DropdownButtonFormField<int>(
                  key: ValueKey('import-class-${selectedClass.id}'),
                  initialValue: selectedClass.id,
                  decoration: const InputDecoration(
                    labelText: 'Classe cible (sans colonne Classe)',
                  ),
                  items: items
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: _busy
                      ? null
                      : (id) => setState(() {
                          _classId = id;
                          _file = null;
                          _preview = null;
                          _selected.clear();
                          _message = null;
                        }),
                ),
              if (selectedClass == null)
                const Text(
                  'Aucune classe active : associez une colonne Classe pour créer les classes nécessaires.',
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _pickAndPreview(selectedClass?.id),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Choisir un fichier CSV'),
                  ),
                  if (_file != null) Text(_file!.name),
                  if (_file != null)
                    TextButton(
                      onPressed: _busy ? null : () => _remap(selectedClass?.id),
                      child: const Text('Modifier la correspondance'),
                    ),
                ],
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(_message!, key: const Key('import-message')),
                ),
              if (preview != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Valides : ${preview.count(ImportRowStatus.valid)} · '
                  'Rejetées : ${preview.count(ImportRowStatus.rejected)} · '
                  'Identifiants en doublon : ${preview.count(ImportRowStatus.duplicateId) + preview.count(ImportRowStatus.duplicateFileId)} · '
                  'Doublons potentiels : ${preview.count(ImportRowStatus.potentialDuplicate)}',
                  key: const Key('import-summary'),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: preview.rows.length,
                    itemBuilder: (context, index) {
                      final row = preview.rows[index];
                      final canSelect =
                          row.status == ImportRowStatus.valid ||
                          row.status == ImportRowStatus.potentialDuplicate ||
                          row.status == ImportRowStatus.duplicateFileId;
                      final name =
                          '${row.student.lastName} ${row.student.firstName}'
                              .trim();
                      final details = [
                        if (row.targetClassName != null)
                          'Classe : ${row.targetClassName}${row.targetClassId == null ? ' (à créer)' : ''}',
                        if (row.student.externalId != null)
                          'Identifiant : ${row.student.externalId}',
                        if (row.message != null) row.message!,
                      ];
                      return CheckboxListTile(
                        key: ValueKey('import-row-${row.student.line}'),
                        value: _selected.contains(row.student.line),
                        onChanged: !canSelect || _busy
                            ? null
                            : (value) => setState(() {
                                if (value == true) {
                                  final id = row.student.externalId;
                                  if (id != null) {
                                    for (final other in preview.rows) {
                                      if (other.student.externalId == id &&
                                          other.targetClassName != null &&
                                          row.targetClassName != null &&
                                          normalizedNameKey(
                                                other.targetClassName!,
                                              ) ==
                                              normalizedNameKey(
                                                row.targetClassName!,
                                              )) {
                                        _selected.remove(other.student.line);
                                      }
                                    }
                                  }
                                  _selected.add(row.student.line);
                                } else {
                                  _selected.remove(row.student.line);
                                }
                              }),
                        title: Text(
                          'Ligne ${row.student.line}${name.isEmpty ? '' : ' — $name'}',
                        ),
                        subtitle: details.isEmpty
                            ? null
                            : Text(details.join('\n')),
                        controlAffinity: ListTileControlAffinity.leading,
                      );
                    },
                  ),
                ),
                FilledButton(
                  key: const Key('import-confirm'),
                  onPressed: _busy || _selected.isEmpty ? null : _confirm,
                  child: Text('Importer ${_selected.length} élève(s)'),
                ),
              ] else
                const Expanded(
                  child: Center(
                    child: Text(
                      'Choisissez un fichier pour afficher sa prévisualisation.',
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const Text(
                'Export des présences : disponible dans une prochaine étape.',
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickAndPreview(int? classId) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final file = await ref.read(csvFilePickerProvider)();
      if (file == null || !mounted) return;
      setState(() {
        _file = file;
        _preview = null;
        _selected.clear();
      });
      const parser = StudentCsvParser();
      final headers = parser.headers(file.bytes);
      var mapping = parser.legacyMapping(headers);
      if (mapping == null) {
        mapping = await _chooseMapping(headers);
        if (mapping == null || !mounted) return;
      }
      await _previewFile(classId, file, mapping);
    } catch (error, stack) {
      final message = _errorMessage(error, stack);
      if (mounted) {
        setState(() {
          _file = null;
          _preview = null;
          _selected.clear();
          _message = message;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<CsvColumnMapping?> _chooseMapping(List<String> headers) =>
      showDialog<CsvColumnMapping>(
        context: context,
        builder: (context) => CsvMappingDialog(headers: headers),
      );

  Future<void> _remap(int? classId) async {
    final file = _file!;
    final mapping = await _chooseMapping(
      const StudentCsvParser().headers(file.bytes),
    );
    if (mapping == null || !mounted) return;
    setState(() {
      _busy = true;
      _preview = null;
      _selected.clear();
      _message = null;
    });
    try {
      await _previewFile(classId, file, mapping);
    } catch (error, stack) {
      final message = _errorMessage(error, stack);
      if (mounted) setState(() => _message = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _previewFile(
    int? classId,
    PickedCsv file,
    CsvColumnMapping mapping,
  ) async {
    final preview = await ref
        .read(studentCsvImportProvider)
        .preview(classId, file.bytes, mapping: mapping);
    if (!mounted) return;
    setState(() {
      _preview = preview;
      _selected
        ..clear()
        ..addAll(
          preview.rows
              .where((row) => row.status == ImportRowStatus.valid)
              .map((row) => row.student.line),
        );
    });
  }

  Future<void> _confirm() async {
    final preview = _preview!;
    final file = _file!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer l’import ?'),
        content: Text(
          '${_selected.length} élève(s) seront ajoutés aux classes indiquées. Les classes manquantes seront créées.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('import-final-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final operation = ref
          .read(studentCsvImportProvider)
          .import(
            preview: preview,
            bytes: file.bytes,
            selectedLines: Set.of(_selected),
          );
      final count = await operation;
      container.invalidate(studentsProvider);
      container.invalidate(classesProvider);
      if (!mounted) return;
      setState(() {
        _preview = null;
        _file = null;
        _selected.clear();
        _message = '$count élève(s) importé(s).';
      });
    } catch (error, stack) {
      final message = _errorMessage(error, stack);
      if (mounted) setState(() => _message = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _errorMessage(Object error, StackTrace stack) {
    if (error is ImportException) {
      return switch (error.failure) {
        ImportFailure.invalidUtf8 => 'Le fichier doit être encodé en UTF-8.',
        ImportFailure.invalidCsv =>
          'Format CSV invalide à la ligne ${error.line}. Vérifiez les guillemets et les fins de ligne.',
        ImportFailure.invalidHeader =>
          'Le fichier ne contient pas d’en-tête CSV valide.',
        ImportFailure.invalidMapping =>
          'La correspondance des colonnes est invalide.',
        ImportFailure.classUnavailable =>
          'La classe sélectionnée n’existe plus ou est archivée.',
        ImportFailure.ambiguousClass => 'Plusieurs classes actives portent des noms équivalents. Renommez-les avant l’import.',
        ImportFailure.openSession =>
          'Terminez ou annulez la session ouverte avant d’importer.',
        ImportFailure.stalePreview => 'Les données ont changé. Sélectionnez à nouveau le fichier pour vérifier les doublons.',
        ImportFailure.noSelection =>
          'Sélectionnez au moins une ligne à importer.',
      };
    }
    if (error is StudentRepositoryException) {
      return studentFailureMessage(error.failure);
    }
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'import CSV',
      ),
    );
    return 'Impossible de lire ou d’importer le fichier. Aucune ligne n’a été enregistrée.';
  }
}
