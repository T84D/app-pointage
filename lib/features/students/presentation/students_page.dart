import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/classroom.dart';
import '../../../domain/entities/student.dart';
import '../../classes/application/class_providers.dart';
import '../application/student_providers.dart';
import 'student_form_dialog.dart';
import 'student_messages.dart';

class StudentsPage extends ConsumerStatefulWidget {
  const StudentsPage({super.key});

  @override
  ConsumerState<StudentsPage> createState() => _StudentsPageState();
}

class _StudentsPageState extends ConsumerState<StudentsPage> {
  int? _classId;
  bool _archived = false;
  bool _busy = false;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(classesProvider(false));
    final archivedClasses = ref.watch(classesProvider(true));
    if (active.hasError || archivedClasses.hasError) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Impossible de charger les classes.'),
          TextButton(
            onPressed: () {
              ref.invalidate(classesProvider(false));
              ref.invalidate(classesProvider(true));
            },
            child: const Text('Réessayer'),
          ),
        ]),
      );
    }
    if (active.isLoading || archivedClasses.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final activeClasses = active.requireValue;
    final allClasses = [...activeClasses, ...archivedClasses.requireValue];
    if (allClasses.isEmpty) {
      return const Center(
          child: Text('Créez une classe pour gérer les élèves.'));
    }
    final selected =
        allClasses.where((item) => item.id == _classId).firstOrNull ??
            allClasses.first;
    final isActiveClass = activeClasses.any((item) => item.id == selected.id);
    final filter =
        (classId: selected.id!, archived: _archived, search: _search);
    final students = ref.watch(studentsProvider(filter));

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Gestion des élèves',
                  style: Theme.of(context).textTheme.headlineSmall),
              FilledButton.icon(
                onPressed:
                    isActiveClass && !_busy ? () => _edit(selected.id!) : null,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un élève'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            key: ValueKey('student-class-${selected.id}'),
            initialValue: selected.id,
            decoration: const InputDecoration(labelText: 'Classe'),
            items: allClasses
                .map((item) => DropdownMenuItem(
                      value: item.id,
                      child: Text(
                          '${item.name}${activeClasses.contains(item) ? '' : ' (archivée)'}'),
                    ))
                .toList(),
            onChanged: _busy ? null : (id) => setState(() => _classId = id),
          ),
          TextField(
            key: const Key('student-search'),
            decoration: const InputDecoration(
                labelText: 'Rechercher par nom ou prénom',
                prefixIcon: Icon(Icons.search)),
            onChanged: (value) => setState(() => _search = value),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Actifs')),
              ButtonSegment(value: true, label: Text('Archivés')),
            ],
            selected: {_archived},
            onSelectionChanged: (value) =>
                setState(() => _archived = value.single),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: students.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Impossible de charger les élèves.'),
                  TextButton(
                    onPressed: () => ref.invalidate(studentsProvider(filter)),
                    child: const Text('Réessayer'),
                  ),
                ]),
              ),
              data: (items) => items.isEmpty
                  ? Center(
                      child: Text(_archived
                          ? 'Aucun élève archivé.'
                          : 'Aucun élève trouvé.'))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final student = items[index];
                        final details = [
                          if (student.externalId != null)
                            'Identifiant : ${student.externalId}',
                          if (student.dateOfBirth != null)
                            'Naissance : ${student.dateOfBirth}',
                          if (student.address != null) student.address!,
                          if (student.postalCode != null ||
                              student.city != null)
                            '${student.postalCode ?? ''} ${student.city ?? ''}'
                                .trim(),
                          if (student.phone != null) student.phone!,
                          if (student.email != null) student.email!,
                          if (student.status != null)
                            'Statut : ${student.status}',
                        ];
                        return Card(
                          child: ListTile(
                            title: Text(
                                '${student.lastName} ${student.firstName}'),
                            subtitle:
                                details.isEmpty ? null : Text(details.join('\n')),
                            trailing: PopupMenuButton<_Action>(
                              tooltip:
                                  'Actions pour ${student.lastName} ${student.firstName}',
                              enabled: !_busy,
                              onSelected: (action) =>
                                  _handle(action, student, activeClasses),
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                    value: _Action.edit,
                                    child: Text('Modifier')),
                                const PopupMenuItem(
                                    value: _Action.transfer,
                                    child: Text('Transférer')),
                                if (_archived)
                                  const PopupMenuItem(
                                      value: _Action.restore,
                                      child: Text('Restaurer'))
                                else
                                  const PopupMenuItem(
                                      value: _Action.archive,
                                      child: Text('Archiver')),
                                const PopupMenuItem(
                                    value: _Action.delete,
                                    child: Text('Supprimer')),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(int classId, [Student? student]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => StudentFormDialog(classId: classId, student: student),
    );
    if (saved == true && mounted) {
      ref.invalidate(studentsProvider);
      _message(student == null ? 'Élève ajouté.' : 'Élève modifié.');
    }
  }

  Future<void> _handle(
      _Action action, Student student, List<Classroom> activeClasses) async {
    if (action == _Action.edit) {
      await _edit(student.classId, student);
      return;
    }
    if (action == _Action.transfer) {
      final destinations =
          activeClasses.where((c) => c.id != student.classId).toList();
      if (destinations.isEmpty) {
        _message('Aucune autre classe active disponible pour le transfert.');
        return;
      }
      final target = await showDialog<int>(
        context: context,
        builder: (context) => SimpleDialog(
          title: const Text('Choisir la classe de destination'),
          children: destinations
              .map((c) => SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, c.id),
                    child: Text(c.name),
                  ))
              .toList(),
        ),
      );
      if (target == null || !mounted) return;
      await _run(
          () => ref
              .read(studentRepositoryProvider)
              .transferStudent(student.id!, target),
          'Élève transféré.');
      return;
    }
    final (title, detail, success) = switch (action) {
      _Action.archive => (
          'Archiver cet élève ?',
          'Il ne figurera plus dans les listes actives ni les nouveaux pointages.',
          'Élève archivé.'
        ),
      _Action.restore => (
          'Restaurer cet élève ?',
          'Sa classe doit être active.',
          'Élève restauré.'
        ),
      _Action.delete => (
          'Supprimer cet élève ?',
          'La suppression est définitive et impossible si des pointages existent.',
          'Élève supprimé.'
        ),
      _ => throw StateError('Action inattendue'),
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          FilledButton(
              key: const Key('confirm-student-action'),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmer')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() {
      final repository = ref.read(studentRepositoryProvider);
      return switch (action) {
        _Action.archive => repository.archiveStudent(student.id!),
        _Action.restore => repository.restoreStudent(student.id!),
        _Action.delete => repository.deleteStudent(student.id!),
        _ => throw StateError('Action inattendue'),
      };
    }, success);
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      ref.invalidate(studentsProvider);
      _message(success);
    } catch (error, stack) {
      final message = studentErrorMessage(error, stack);
      if (mounted) _message(message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

enum _Action { edit, transfer, archive, restore, delete }
