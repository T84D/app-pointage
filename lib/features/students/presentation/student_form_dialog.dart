import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/student.dart';
import '../application/student_providers.dart';
import 'student_messages.dart';

class StudentFormDialog extends ConsumerStatefulWidget {
  const StudentFormDialog({required this.classId, this.student, super.key});

  final int classId;
  final Student? student;

  @override
  ConsumerState<StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<StudentFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _last;
  late final TextEditingController _first;
  late final TextEditingController _external;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _last = TextEditingController(text: widget.student?.lastName);
    _first = TextEditingController(text: widget.student?.firstName);
    _external = TextEditingController(text: widget.student?.externalId);
  }

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _external.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
            widget.student == null ? 'Ajouter un élève' : 'Modifier l’élève'),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const Key('student-last-name'),
                    controller: _last,
                    decoration: const InputDecoration(labelText: 'Nom'),
                    validator: (value) => _validateName(value, 'nom'),
                  ),
                  TextFormField(
                    key: const Key('student-first-name'),
                    controller: _first,
                    decoration: const InputDecoration(labelText: 'Prénom'),
                    validator: (value) => _validateName(value, 'prénom'),
                  ),
                  TextFormField(
                    key: const Key('student-external-id'),
                    controller: _external,
                    decoration: const InputDecoration(
                        labelText: 'Identifiant externe (facultatif)'),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  String? _validateName(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.runes.length > 100) {
      return 'Le $label est obligatoire et limité à 100 caractères.';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repository = ref.read(studentRepositoryProvider);
      if (widget.student == null) {
        await repository.createStudent(Student(
          id: null,
          classId: widget.classId,
          lastName: _last.text,
          firstName: _first.text,
          externalId: _external.text,
        ));
      } else {
        await repository.updateStudent(
          id: widget.student!.id!,
          lastName: _last.text,
          firstName: _first.text,
          externalId: _external.text,
        );
      }
      container.invalidate(studentsProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (error, stack) {
      final message = studentErrorMessage(error, stack);
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
