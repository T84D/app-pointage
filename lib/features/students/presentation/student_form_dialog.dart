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
  late final TextEditingController _birthDate;
  late final TextEditingController _address;
  late final TextEditingController _postalCode;
  late final TextEditingController _city;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _status;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _last = TextEditingController(text: widget.student?.lastName);
    _first = TextEditingController(text: widget.student?.firstName);
    _external = TextEditingController(text: widget.student?.externalId);
    _birthDate = TextEditingController(text: widget.student?.dateOfBirth);
    _address = TextEditingController(text: widget.student?.address);
    _postalCode = TextEditingController(text: widget.student?.postalCode);
    _city = TextEditingController(text: widget.student?.city);
    _phone = TextEditingController(text: widget.student?.phone);
    _email = TextEditingController(text: widget.student?.email);
    _status = TextEditingController(text: widget.student?.status);
  }

  @override
  void dispose() {
    _last.dispose();
    _first.dispose();
    _external.dispose();
    _birthDate.dispose();
    _address.dispose();
    _postalCode.dispose();
    _city.dispose();
    _phone.dispose();
    _email.dispose();
    _status.dispose();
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
                  TextFormField(
                    key: const Key('student-date-of-birth'),
                    controller: _birthDate,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Date de naissance (AAAA-MM-JJ)',
                    ),
                    validator: (value) {
                      final date = value?.trim() ?? '';
                      if (date.isEmpty) return null;
                      final match =
                          RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(date);
                      if (match == null) return 'Utilisez le format AAAA-MM-JJ.';
                      final year = int.parse(match[1]!);
                      final month = int.parse(match[2]!);
                      final day = int.parse(match[3]!);
                      final parsed = DateTime.utc(year, month, day);
                      if (parsed.year != year ||
                          parsed.month != month ||
                          parsed.day != day) {
                        return 'Date de naissance invalide.';
                      }
                      return null;
                    },
                  ),
                  TextFormField(
                    key: const Key('student-address'),
                    controller: _address,
                    maxLength: 500,
                    decoration: const InputDecoration(labelText: 'Adresse'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('student-postal-code'),
                          controller: _postalCode,
                          maxLength: 20,
                          decoration:
                              const InputDecoration(labelText: 'Code postal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          key: const Key('student-city'),
                          controller: _city,
                          maxLength: 100,
                          decoration: const InputDecoration(labelText: 'Ville'),
                        ),
                      ),
                    ],
                  ),
                  TextFormField(
                    key: const Key('student-phone'),
                    controller: _phone,
                    maxLength: 50,
                    decoration: const InputDecoration(labelText: 'Téléphone'),
                  ),
                  TextFormField(
                    key: const Key('student-email'),
                    controller: _email,
                    maxLength: 254,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'E-mail'),
                  ),
                  TextFormField(
                    key: const Key('student-status'),
                    controller: _status,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Statut'),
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
          dateOfBirth: _birthDate.text,
          address: _address.text,
          postalCode: _postalCode.text,
          city: _city.text,
          phone: _phone.text,
          email: _email.text,
          status: _status.text,
        ));
      } else {
        await repository.updateStudent(
          id: widget.student!.id!,
          lastName: _last.text,
          firstName: _first.text,
          externalId: _external.text,
          dateOfBirth: _birthDate.text,
          address: _address.text,
          postalCode: _postalCode.text,
          city: _city.text,
          phone: _phone.text,
          email: _email.text,
          status: _status.text,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error, stack) {
      final message = studentErrorMessage(error, stack);
      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
