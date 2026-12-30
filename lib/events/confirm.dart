import 'package:material_ui/material_ui.dart';

/// Asks whether to do something, and returns whether the user agreed.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String actionName,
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
          child: Text(actionName),
        ),
      ],
    ),
  );
  return isConfirmed ?? false;
}
