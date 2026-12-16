import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/classroom.dart';

class ClassFormDialog extends StatefulWidget {
  const ClassFormDialog({required this.classroom, super.key});

  final Classroom? classroom;

  @override
  State<ClassFormDialog> createState() => _ClassFormDialogState();
}

class _ClassFormDialogState extends State<ClassFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.classroom?.name);
    _descriptionController = TextEditingController(
      text: widget.classroom?.description,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.classroom != null;

    return AlertDialog(
      title: Text(isEditing ? 'Modifier la classe' : 'Créer une classe'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  key: const Key('class-name'),
                  controller: _nameController,
                  autofocus: true,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la classe',
                    hintText: 'Ex. 6e A',
                  ),
                  validator: (value) {
                    final name = value?.trim() ?? '';
                    if (name.isEmpty) {
                      return 'Le nom de la classe est obligatoire.';
                    }
                    if (name.runes.length > 100) {
                      return 'Le nom ne peut pas dépasser 100 caractères.';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  key: const Key('class-description'),
                  controller: _descriptionController,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (facultative)',
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if ((value ?? '').runes.length > 500) {
                      return 'La description ne peut pas dépasser 500 caractères.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Enregistrer' : 'Créer la classe'),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final description = _descriptionController.text.trim();
    Navigator.of(context).pop(
      Classroom(
        id: widget.classroom?.id,
        name: _nameController.text,
        description: description.isEmpty ? null : description,
      ),
    );
  }
}
