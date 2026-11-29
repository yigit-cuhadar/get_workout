import 'package:material_ui/material_ui.dart';
import 'package:forge_admin/forge_admin.dart';

import '../../features/exercises/domain/vocabulary.dart';
import 'admin_text.dart';

// Kept while lib/admin/app_settings imports them from this path.
export 'package:forge_admin/forge_admin.dart' show FormSection, maxFormWidth;

class CodePicker<T extends Coded> extends StatelessWidget {
  const CodePicker({
    super.key,
    required this.label,
    required this.values,
    required this.value,
    required this.onChanged,
    this.optional = false,
    this.problems = const [],
  });

  final String label;
  final List<T> values;
  final T? value;
  final ValueChanged<T?> onChanged;
  final bool optional;
  final List<String> problems;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<T?>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            if (optional || value == null)
              DropdownMenuItem(child: Text(optional ? 'None' : 'Choose')),
            for (final value in values)
              DropdownMenuItem(value: value, child: Text(codeLabel(value))),
          ],
          onChanged: onChanged,
        ),
        FieldProblems(problems),
      ],
    );
  }
}

/// A dialog that picks one of [choices] (exercise ids) by name or id, and
/// pops it.
class ExercisePickerDialog extends StatefulWidget {
  const ExercisePickerDialog({
    super.key,
    required this.choices,
    required this.names,
  });

  final List<String> choices;
  final Map<String, String> names;

  @override
  State<ExercisePickerDialog> createState() => _ExercisePickerDialogState();
}

class _ExercisePickerDialogState extends State<ExercisePickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final needle = _query.trim().toLowerCase();
    final matches = [
      for (final id in widget.choices)
        if ('$id ${widget.names[id]}'.toLowerCase().contains(needle)) id,
    ];
    return AlertDialog(
      title: const Text('Pick an exercise'),
      content: SizedBox(
        width: maxFormWidth / 2,
        height: MediaQuery.sizeOf(context).height / 2,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Search name or id',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (query) => setState(() => _query = query),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final id = matches[index];
                  return ListTile(
                    title: Text(widget.names[id] ?? id),
                    subtitle: Text(id),
                    onTap: () => Navigator.pop(context, id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
