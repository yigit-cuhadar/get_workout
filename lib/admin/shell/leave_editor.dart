import 'package:material_ui/material_ui.dart';

/// Asks before unsaved changes to [what] ("exercise", "program") are lost,
/// for an editor page's `mayLeave`: true when the page may be left, which
/// it always may without changes.
Future<bool> askToLeaveEditor(
  BuildContext context, {
  required bool dirty,
  required String what,
}) async {
  if (!dirty || !context.mounted) return true;
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Leave without saving?'),
      content: Text('Your unsaved changes to this $what will be lost.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Stay'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Leave'),
        ),
      ],
    ),
  );
  return leave ?? false;
}
