import 'package:material_ui/material_ui.dart';

import '../application/csv_import_models.dart';

class CsvMappingDialog extends StatefulWidget {
  const CsvMappingDialog({super.key, required this.headers});

  final List<String> headers;

  @override
  State<CsvMappingDialog> createState() => _CsvMappingDialogState();
}

class _CsvMappingDialogState extends State<CsvMappingDialog> {
  int? _lastName;
  int? _firstName;
  int? _fullName;
  int? _externalId;
  int? _className;
  String? _error;

  @override
  void initState() {
    super.initState();
    int? find(List<String> names) {
      final index = widget.headers.indexWhere(
        (header) => names.contains(header.trim().toLowerCase()),
      );
      return index < 0 ? null : index;
    }

    _fullName = find(['nom prenom', 'nom prénom']);
    if (_fullName == null) {
      _lastName = find(['nom']);
      _firstName = find(['prenom', 'prénom']);
    }
    _externalId = find(['identifiant']);
    _className = find(['classe', 'classe m']);
  }

  @override
  Widget build(BuildContext context) {
    Widget selector(String label, int? value, ValueChanged<int?> onChanged) {
      return DropdownButtonFormField<int>(
        key: ValueKey('mapping-$label'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          const DropdownMenuItem<int>(value: null, child: Text('Ignorer')),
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

    return AlertDialog(
      title: const Text('Correspondance des colonnes'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choisissez soit un nom complet, soit un nom et un prénom séparés. Les autres colonnes sont ignorées.',
              ),
              selector('Nom', _lastName, (value) => _lastName = value),
              selector('Prénom', _firstName, (value) => _firstName = value),
              selector('Nom + prénom', _fullName, (value) => _fullName = value),
              selector(
                'Identifiant',
                _externalId,
                (value) => _externalId = value,
              ),
              selector('Classe', _className, (value) => _className = value),
              if (_error != null) Text(_error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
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
            Navigator.pop(context, mapping);
          },
          child: const Text('Prévisualiser'),
        ),
      ],
    );
  }
}
