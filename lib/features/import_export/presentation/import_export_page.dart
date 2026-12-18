import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/name_normalization.dart';
import '../../../domain/entities/classroom.dart';
import '../../../domain/repositories/student_repository_exception.dart';
import '../../attendance/application/attendance_providers.dart';
import '../../classes/application/class_providers.dart';
import '../../students/application/student_providers.dart';
import '../../students/presentation/student_messages.dart';
import '../application/csv_import_models.dart';
import '../application/csv_import_providers.dart';
import '../application/student_csv_parser.dart';
import 'csv_mapping_editor.dart';

class ImportExportPage extends ConsumerStatefulWidget {
  const ImportExportPage({super.key});

  @override
  ConsumerState<ImportExportPage> createState() => _ImportExportPageState();
}

class _ImportExportPageState extends ConsumerState<ImportExportPage> {
  int _step = 1;
  int? _classId;
  PickedCsv? _file;
  List<String> _headers = [];
  CsvColumnMapping? _mapping;
  bool _mappingConfirmed = false;
  bool _editing = false;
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
          final titles = [
            'Sélectionner le CSV',
            'Vérifier les colonnes détectées',
            'Prévisualiser les élèves et les classes',
            'Confirmer l’import',
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Importer des élèves',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Étape $_step sur 4 — ${titles[_step - 1]}',
                key: const Key('import-step'),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(_message!, key: const Key('import-message')),
                ),
              const SizedBox(height: 8),
              Expanded(
                child: switch (_step) {
                  1 => _fileStep(),
                  2 => _mappingStep(items, selectedClass),
                  3 => _previewStep(),
                  _ => _confirmationStep(),
                },
              ),
              const SizedBox(height: 8),
            ],
          );
        },
      ),
    );
  }

  Widget _fileStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Choisissez un fichier CSV exporté par votre établissement.'),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _busy ? null : _pickFile,
        icon: const Icon(Icons.upload_file),
        label: const Text('Choisir un fichier CSV'),
      ),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: _busy ? null : _exportAttendances,
        icon: const Icon(Icons.download),
        label: const Text('Exporter toutes les présences'),
      ),
    ],
  );

  Future<void> _exportAttendances() async {
    final repository = ref.read(attendanceRepositoryProvider);
    final save = ref.read(saveAttendanceCsvProvider);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final sessions = await repository.getAttendanceExport();
      if (sessions.isEmpty) {
        if (mounted) setState(() => _message = 'Aucune présence à exporter.');
        return;
      }
      final saved = await save(attendanceCsvForSessions(sessions));
      if (saved && mounted) {
        setState(() => _message = 'Export des présences enregistré.');
      }
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'export des présences',
        ),
      );
      if (mounted) {
        setState(() => _message = 'Impossible d’exporter les présences.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _mappingStep(List<Classroom> items, Classroom? selectedClass) {
    final mapping = _mapping!;
    String source(int? index) =>
        index == null ? 'Non utilisé' : _headers[index];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Fichier : ${_file!.name}'),
          const SizedBox(height: 8),
          if (!_mappingConfirmed)
            const Text(
              'Certaines colonnes sont ambiguës ou manquantes. Vérifiez la correspondance.',
            ),
          if (_editing)
            CsvMappingEditor(
              headers: _headers,
              initialMapping: mapping,
              onCancel: () => setState(() => _editing = false),
              onApply: (value) => setState(() {
                _mapping = value;
                _mappingConfirmed = true;
                _editing = false;
                _preview = null;
                _selected.clear();
              }),
            )
          else ...[
            if (_mappingConfirmed) const Text('Colonnes reconnues :'),
            if (mapping.fullName != null)
              Text('Nom complet : ${source(mapping.fullName)}')
            else ...[
              Text('Nom : ${source(mapping.lastName)}'),
              Text('Prénom : ${source(mapping.firstName)}'),
            ],
            Text('Identifiant : ${source(mapping.externalId)}'),
            Text('Classe : ${source(mapping.className)}'),
            const Text('Les autres colonnes ne seront pas importées.'),
            TextButton(
              onPressed: _busy ? null : () => setState(() => _editing = true),
              child: const Text('Modifier la correspondance'),
            ),
            if (mapping.className == null)
              if (selectedClass == null)
                const Text(
                  'Créez une classe active ou associez une colonne Classe.',
                )
              else
                DropdownButtonFormField<int>(
                  key: ValueKey('import-class-${selectedClass.id}'),
                  initialValue: selectedClass.id,
                  decoration: const InputDecoration(labelText: 'Classe cible'),
                  items: items
                      .map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: _busy
                      ? null
                      : (id) => setState(() => _classId = id),
                ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _busy ? null : () => _goTo(1),
                  child: const Text('Retour'),
                ),
                FilledButton(
                  key: const Key('mapping-next'),
                  onPressed:
                      _busy ||
                          !_mappingConfirmed ||
                          (mapping.className == null && selectedClass == null)
                      ? null
                      : () => _loadPreview(selectedClass?.id),
                  child: const Text('Prévisualiser'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Set<String> _classNames(
    Iterable<ImportPreviewRow> rows, {
    bool missing = false,
  }) => rows
      .where(
        (row) =>
            row.targetClassName != null &&
            (!missing || row.targetClassId == null),
      )
      .map((row) => normalizedNameKey(row.targetClassName!))
      .toSet();

  Widget _previewStep() {
    final preview = _preview!;
    final duplicates =
        preview.count(ImportRowStatus.duplicateId) +
        preview.count(ImportRowStatus.duplicateFileId) +
        preview.count(ImportRowStatus.potentialDuplicate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Élèves détectés : ${preview.rows.length} · '
          'Classes détectées : ${_classNames(preview.rows).length} · '
          'Classes à créer : ${_classNames(preview.rows, missing: true).length}\n'
          'Doublons : $duplicates · Lignes invalides : ${preview.count(ImportRowStatus.rejected)}',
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
              final parsedName =
                  '${row.student.lastName} ${row.student.firstName}'.trim();
              final name = parsedName.isEmpty
                  ? row.student.rawFullName ?? ''
                  : parsedName;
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
                                  normalizedNameKey(other.targetClassName!) ==
                                      normalizedNameKey(row.targetClassName!)) {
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
                subtitle: details.isEmpty ? null : Text(details.join('\n')),
                controlAffinity: ListTileControlAffinity.leading,
              );
            },
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: _busy ? null : () => _goTo(2),
              child: const Text('Retour'),
            ),
            FilledButton(
              key: const Key('import-confirm'),
              onPressed: _busy || _selected.isEmpty ? null : () => _goTo(4),
              child: Text('Continuer avec ${_selected.length} élève(s)'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _confirmationStep() {
    final rows = _preview!.rows.where(
      (row) => _selected.contains(row.student.line),
    );
    final newClasses = <String, String>{};
    for (final row in rows.where((row) => row.targetClassId == null)) {
      final name = row.targetClassName!;
      newClasses.putIfAbsent(normalizedNameKey(name), () => name);
    }
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${_selected.length} élève(s) seront ajoutés.'),
          Text('${newClasses.length} classe(s) seront créées.'),
          if (newClasses.isNotEmpty)
            Text('Classes à créer : ${newClasses.values.join(', ')}'),
          const Text('Aucun élève existant ne sera supprimé ou remplacé.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _busy ? null : () => _goTo(3),
                child: const Text('Retour'),
              ),
              FilledButton(
                key: const Key('import-final-confirm'),
                onPressed: _busy ? null : _confirm,
                child: const Text('Confirmer l’import'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _goTo(int step) => setState(() {
    _step = step;
    _message = null;
  });

  Future<void> _pickFile() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final file = await ref.read(csvFilePickerProvider)();
      if (file == null || !mounted) return;
      const parser = StudentCsvParser();
      final headers = parser.headers(file.bytes);
      final detection = parser.detectColumns(headers);
      final confirmed =
          !detection.ambiguous && detection.mapping.isValidFor(headers.length);
      setState(() {
        _file = file;
        _headers = headers;
        _mapping = detection.mapping;
        _mappingConfirmed = confirmed;
        _editing = !confirmed;
        _preview = null;
        _selected.clear();
        _step = 2;
      });
    } catch (error, stack) {
      final message = _errorMessage(error, stack);
      if (mounted) setState(() => _message = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadPreview(int? classId) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final preview = await ref
          .read(studentCsvImportProvider)
          .preview(classId, _file!.bytes, mapping: _mapping);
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
        _step = 3;
      });
    } catch (error, stack) {
      final message = _errorMessage(error, stack);
      if (mounted) setState(() => _message = message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final count = await ref
          .read(studentCsvImportProvider)
          .import(
            preview: _preview!,
            bytes: _file!.bytes,
            selectedLines: Set.of(_selected),
          );
      container.invalidate(studentsProvider);
      container.invalidate(classesProvider);
      if (!mounted) return;
      setState(() {
        _step = 1;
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
        ImportFailure.ambiguousDelimiter => 'Séparateur ambigu : placez les champs contenant des virgules ou points-virgules entre guillemets.',
        ImportFailure.invalidMapping =>
          'La correspondance des colonnes est invalide.',
        ImportFailure.classUnavailable =>
          'La classe sélectionnée n’existe plus ou est archivée.',
        ImportFailure.ambiguousClass => 'Plusieurs classes actives portent des noms équivalents. Renommez-les avant l’import.',
        ImportFailure.openSession =>
          'Terminez ou annulez la session ouverte avant d’importer.',
        ImportFailure.stalePreview => 'Les données ont changé. Revenez à la prévisualisation pour vérifier les doublons.',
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
