import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/classroom.dart';
import '../../../domain/repositories/class_repository_exception.dart';
import '../application/class_providers.dart';
import 'class_form_dialog.dart';

class ClassesPage extends ConsumerWidget {
  const ClassesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Gestion des classes',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _editClass(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Nouvelle classe'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const TabBar(
              tabs: [
                Tab(text: 'Actives'),
                Tab(text: 'Archivées'),
              ],
            ),
            const SizedBox(height: 12),
            const Expanded(
              child: TabBarView(
                children: [
                  _ClassesList(archived: false),
                  _ClassesList(archived: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editClass(
    BuildContext context,
    WidgetRef ref, {
    Classroom? classroom,
  }) async {
    final editedClass = await showDialog<Classroom>(
      context: context,
      builder: (context) => ClassFormDialog(classroom: classroom),
    );
    if (editedClass == null || !context.mounted) return;

    await _runClassAction(context, () async {
      final repository = ref.read(classRepositoryProvider);
      if (classroom == null) {
        await repository.createClass(editedClass);
      } else {
        await repository.updateClass(editedClass);
      }
    }, classroom == null ? 'Classe créée.' : 'Classe modifiée.');
  }
}

class _ClassesList extends ConsumerWidget {
  const _ClassesList({required this.archived});

  final bool archived;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(classesProvider(archived))
        .when(
          data: (classrooms) {
            if (classrooms.isEmpty) {
              return Center(
                child: Text(
                  archived
                      ? 'Aucune classe archivée.'
                      : 'Aucune classe pour le moment.',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: classrooms.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) =>
                  _ClassTile(classroom: classrooms[index], archived: archived),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Impossible de charger les classes.'),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(classesProvider(archived)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ),
          ),
        );
  }
}

class _ClassTile extends ConsumerWidget {
  const _ClassTile({required this.classroom, required this.archived});

  final Classroom classroom;
  final bool archived;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.meeting_room_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(classroom.name),
        subtitle: classroom.description == null
            ? null
            : Text(classroom.description!),
        trailing: PopupMenuButton<_ClassAction>(
          tooltip: 'Actions pour ${classroom.name}',
          onSelected: (action) => _handleAction(context, ref, action),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: _ClassAction.edit,
              child: Text('Modifier'),
            ),
            if (archived)
              const PopupMenuItem(
                value: _ClassAction.restore,
                child: Text('Restaurer'),
              )
            else
              const PopupMenuItem(
                value: _ClassAction.archive,
                child: Text('Archiver'),
              ),
            const PopupMenuItem(
              value: _ClassAction.delete,
              child: Text('Supprimer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    _ClassAction action,
  ) async {
    switch (action) {
      case _ClassAction.edit:
        await _showEditDialog(context, ref);
        return;
      case _ClassAction.archive:
        await _confirmAndRun(
          context,
          title: 'Archiver la classe ?',
          message: 'La classe restera consultable dans les archives. Elle ne pourra pas être archivée tant qu’une session est ouverte.',
          confirmLabel: 'Archiver',
          successMessage: 'Classe archivée.',
          action: () =>
              ref.read(classRepositoryProvider).archiveClass(classroom.id!),
        );
        return;
      case _ClassAction.restore:
        await _confirmAndRun(
          context,
          title: 'Restaurer la classe ?',
          message: 'La classe redeviendra active. Son nom doit être unique parmi les classes actives.',
          confirmLabel: 'Restaurer',
          successMessage: 'Classe restaurée.',
          action: () =>
              ref.read(classRepositoryProvider).restoreClass(classroom.id!),
        );
        return;
      case _ClassAction.delete:
        await _confirmAndRun(
          context,
          title: 'Supprimer la classe ?',
          message: 'Cette suppression est définitive. Elle est impossible si la classe contient des élèves ou possède des sessions de pointage.',
          confirmLabel: 'Supprimer',
          successMessage: 'Classe supprimée.',
          action: () =>
              ref.read(classRepositoryProvider).deleteClass(classroom.id!),
        );
        return;
    }
  }

  Future<void> _showEditDialog(BuildContext context, WidgetRef ref) async {
    final editedClass = await showDialog<Classroom>(
      context: context,
      builder: (context) => ClassFormDialog(classroom: classroom),
    );
    if (editedClass == null || !context.mounted) return;

    await _runClassAction(
      context,
      () => ref.read(classRepositoryProvider).updateClass(editedClass),
      'Classe modifiée.',
    );
  }

  Future<void> _confirmAndRun(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    required String successMessage,
    required Future<void> Function() action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const Key('confirm-class-action'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await _runClassAction(context, action, successMessage);
  }
}

enum _ClassAction { edit, archive, restore, delete }

Future<void> _runClassAction(
  BuildContext context,
  Future<void> Function() action,
  String successMessage,
) async {
  final container = ProviderScope.containerOf(context, listen: false);
  try {
    await action();
    container
      ..invalidate(classesProvider(false))
      ..invalidate(classesProvider(true));
    if (context.mounted) _showMessage(context, successMessage);
  } on ClassRepositoryException catch (error) {
    if (context.mounted) {
      _showMessage(context, _classFailureMessage(error.failure));
    }
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'gestion des classes',
      ),
    );
    if (context.mounted) {
      _showMessage(context, 'Une erreur est survenue. Veuillez réessayer.');
    }
  }
}

String _classFailureMessage(ClassRepositoryFailure failure) {
  return switch (failure) {
    ClassRepositoryFailure.invalidClass =>
      'Les informations de la classe sont invalides.',
    ClassRepositoryFailure.invalidName =>
      'Le nom de la classe est obligatoire et limité à 100 caractères.',
    ClassRepositoryFailure.invalidDescription =>
      'La description ne peut pas dépasser 500 caractères.',
    ClassRepositoryFailure.nameAlreadyExists =>
      'Une classe active porte déjà ce nom.',
    ClassRepositoryFailure.classNotFound => 'Cette classe n’existe plus.',
    ClassRepositoryFailure.classAlreadyArchived =>
      'Cette classe est déjà archivée.',
    ClassRepositoryFailure.classAlreadyActive =>
      'Cette classe est déjà active.',
    ClassRepositoryFailure.classHasOpenSession =>
      'Terminez ou annulez la session ouverte avant d’archiver cette classe.',
    ClassRepositoryFailure.classHasStudents =>
      'Supprimez ou transférez d’abord les élèves de cette classe.',
    ClassRepositoryFailure.classHasSessions => 'Cette classe ne peut pas être supprimée car elle possède des sessions de pointage.',
    ClassRepositoryFailure.classHasReferences =>
      'Cette classe est encore utilisée par des élèves ou des sessions.',
  };
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
