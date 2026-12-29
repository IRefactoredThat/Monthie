import 'package:material_ui/material_ui.dart';

/// Asks whether to delete something, and returns whether the user agreed.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  String? message,
}) async {
  final isConfirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return isConfirmed ?? false;
}
