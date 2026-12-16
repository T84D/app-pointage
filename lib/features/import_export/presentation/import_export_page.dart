import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../classes/application/class_providers.dart';
import '../../students/application/student_providers.dart';
import '../application/csv_import_models.dart';
import '../application/csv_import_providers.dart';

class ImportExportPage extends ConsumerStatefulWidget {
  const ImportExportPage({super.key});

  @override
  ConsumerState<ImportExportPage> createState() => _ImportExportPageState();
}

class _ImportExportPageState extends ConsumerState<ImportExportPage> {
  PickedCsv? _file;
  ImportPreview? _preview;
  ImportMode _mode = ImportMode.replace;
  bool _busy = false;
  String? _message;

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Importer des classes et des élèves',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          SegmentedButton<ImportMode>(
            segments: const [
              ButtonSegment(
                value: ImportMode.replace,
                label: Text('Remplacer les classes'),
              ),
              ButtonSegment(
                value: ImportMode.add,
                label: Text('Ajouter les nouvelles classes'),
              ),
            ],
            selected: {_mode},
            onSelectionChanged: _busy
                ? null
                : (value) => setState(() {
                      _mode = value.single;
                      _preview = null;
                      _message = null;
                    }),
          ),
          const SizedBox(height: 8),
          Text(
            _mode == ImportMode.replace
                ? 'Le fichier devient la liste complète des classes actives. Les classes et élèves avec un historique seront archivés; ceux sans historique seront supprimés.'
                : 'Les classes déjà présentes restent inchangées. Seules les classes absentes de la base et leurs élèves seront ajoutés.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : _pickAndPreview,
                icon: const Icon(Icons.upload_file),
                label: const Text('Choisir un fichier CSV'),
              ),
              if (_file != null) Text(_file!.name),
            ],
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_message!, key: const Key('import-message')),
            ),
          if (preview == null)
            const Expanded(
              child: Center(
                child: Text('Choisissez un CSV pour vérifier son contenu.'),
              ),
            )
          else ...[
            const SizedBox(height: 12),
            Text(
              'À importer : ${preview.count(ImportRowStatus.valid)} · '
              'Classes déjà présentes : ${preview.count(ImportRowStatus.existingClass)} · '
              'À corriger : ${preview.count(ImportRowStatus.rejected)}',
              key: const Key('import-summary'),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: preview.rows.length,
                itemBuilder: (context, index) {
                  final row = preview.rows[index];
                  final student = row.student;
                  final details = [
                    if (student.dateOfBirth != null)
                      'Né(e) le ${student.dateOfBirth}',
                    if (student.address != null) student.address!,
                    if (student.postalCode != null || student.city != null)
                      '${student.postalCode ?? ''} ${student.city ?? ''}'.trim(),
                    if (student.phone != null) 'Tél. : ${student.phone}',
                    if (student.email != null) student.email!,
                    if (student.status != null) 'Statut : ${student.status}',
                    'Classe : ${student.className}',
                    if (row.message != null) row.message!,
                  ];
                  return ListTile(
                    key: ValueKey('import-row-${student.line}'),
                    title: Text(
                      'Ligne ${student.line} — '
                      '${student.lastName} ${student.firstName}',
                    ),
                    subtitle: Text(details.join('\n')),
                    leading: Icon(
                      row.status == ImportRowStatus.valid
                          ? Icons.check_circle_outline
                          : row.status == ImportRowStatus.rejected
                              ? Icons.error_outline
                              : Icons.info_outline,
                    ),
                  );
                },
              ),
            ),
            FilledButton(
              key: const Key('import-confirm'),
              onPressed: _busy ||
                      (preview.count(ImportRowStatus.valid) == 0 &&
                          !(_mode == ImportMode.replace &&
                              preview.rows.isEmpty)) ||
                      preview.count(ImportRowStatus.rejected) > 0
                  ? null
                  : _confirm,
              child: Text(
                _mode == ImportMode.replace && preview.rows.isEmpty
                    ? 'Remplacer par une liste vide'
                    : 'Lancer l’import',
              ),
            ),
          ],
          const SizedBox(height: 8),
          const Text('Export des présences : disponible dans une prochaine étape.'),
        ],
      ),
    );
  }

  Future<void> _pickAndPreview() async {
    setState(() {
      _busy = true;
      _message = null;
      _preview = null;
    });
    try {
      final file = await ref.read(csvFilePickerProvider)();
      if (file == null || !mounted) return;
      final preview = await ref
          .read(studentCsvImportProvider)
          .preview(file.bytes, _mode);
      if (!mounted) return;
      setState(() {
        _file = file;
        _preview = preview;
      });
    } catch (error, stack) {
      if (mounted) setState(() => _message = _errorMessage(error, stack));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final preview = _preview!;
    final file = _file!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer l’import ?'),
        content: Text(
          _mode == ImportMode.replace
              ? 'Les classes actives seront remplacées par celles du fichier. Les données liées à des pointages seront conservées en archives.'
              : 'Les classes déjà présentes ne seront pas modifiées. Seules les nouvelles classes du fichier seront ajoutées.',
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
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final count = await ref.read(studentCsvImportProvider).import(
            preview: preview,
            bytes: file.bytes,
          );
      if (!mounted) return;
      ref
        ..invalidate(studentsProvider)
        ..invalidate(classesProvider(false))
        ..invalidate(classesProvider(true));
      setState(() {
        _preview = null;
        _file = null;
        _message = '$count élève(s) importé(s).';
      });
    } catch (error, stack) {
      if (mounted) setState(() => _message = _errorMessage(error, stack));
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
          'En-tête invalide. Vérifiez les colonnes NOM, Prenom, DATE NAISSANCE M, ADRESSE M, CODE POSTAL M, VILLE M, TEL M, MEL M, STATUT M M et CLASSE M.',
        ImportFailure.invalidRows =>
          error.message ?? 'Certaines lignes doivent être corrigées.',
        ImportFailure.openSession =>
          'Terminez ou annulez les sessions ouvertes avant de remplacer les classes.',
        ImportFailure.stalePreview =>
          'Les données ont changé. Sélectionnez à nouveau le fichier pour vérifier son contenu.',
      };
    }
    FlutterError.reportError(FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'import CSV des classes et élèves',
    ));
    return 'Impossible de lire ou d’importer le fichier. Aucune modification n’a été enregistrée.';
  }
}
