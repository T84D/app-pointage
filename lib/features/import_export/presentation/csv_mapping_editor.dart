import 'package:material_ui/material_ui.dart';

import '../application/csv_import_models.dart';

class CsvMappingEditor extends StatefulWidget {
  const CsvMappingEditor({
    super.key,
    required this.headers,
    required this.initialMapping,
    required this.onApply,
    required this.onCancel,
  });

  final List<String> headers;
  final CsvColumnMapping initialMapping;
  final ValueChanged<CsvColumnMapping> onApply;
  final VoidCallback onCancel;

  @override
  State<CsvMappingEditor> createState() => _CsvMappingEditorState();
}

class _CsvMappingEditorState extends State<CsvMappingEditor> {
  late int? _lastName = widget.initialMapping.lastName;
  late int? _firstName = widget.initialMapping.firstName;
  late int? _fullName = widget.initialMapping.fullName;
  late int? _externalId = widget.initialMapping.externalId;
  late int? _className = widget.initialMapping.className;
  String? _error;

  @override
  Widget build(BuildContext context) {
    Widget selector(String label, int? value, ValueChanged<int?> onChanged) {
      return DropdownButtonFormField<int>(
        key: ValueKey('mapping-$label'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          const DropdownMenuItem<int>(value: null, child: Text('Non utilisé')),
          for (var i = 0; i < widget.headers.length; i++)
            DropdownMenuItem(
              value: i,
              child: Text(
                '${i + 1} — ${widget.headers[i]}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) => setState(() {
          onChanged(value);
          _error = null;
        }),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Choisissez un nom complet ou un nom et un prénom séparés.'),
        selector('Nom', _lastName, (value) => _lastName = value),
        selector('Prénom', _firstName, (value) => _firstName = value),
        selector('Nom + prénom', _fullName, (value) => _fullName = value),
        selector('Identifiant', _externalId, (value) => _externalId = value),
        selector('Classe', _className, (value) => _className = value),
        if (_error != null) Text(_error!),
        Wrap(
          spacing: 8,
          children: [
            TextButton(
              onPressed: widget.onCancel,
              child: const Text('Annuler'),
            ),
            FilledButton(
              key: const Key('mapping-confirm'),
              onPressed: () {
                final mapping = CsvColumnMapping(
                  lastName: _lastName,
                  firstName: _firstName,
                  fullName: _fullName,
                  externalId: _externalId,
                  className: _className,
                );
                if (!mapping.isValidFor(widget.headers.length)) {
                  setState(
                    () => _error = 'Choisissez des colonnes distinctes pour le nom et le prénom, ou une seule colonne de nom complet.',
                  );
                  return;
                }
                widget.onApply(mapping);
              },
              child: const Text('Utiliser cette correspondance'),
            ),
          ],
        ),
      ],
    );
  }
}
