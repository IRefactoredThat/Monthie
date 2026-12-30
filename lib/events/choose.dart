import 'package:material_ui/material_ui.dart';

/// Lets the user choose one of some options, which are shown by their texts.
///
/// Returns `null` if it was cancelled.
Future<T?> choose<T extends Object>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
}) => showDialog<T>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      for (final MapEntry(key: option, value: text) in options.entries)
        SimpleDialogOption(
          padding: const .symmetric(horizontal: 24, vertical: 14),
          onPressed: () => Navigator.pop(context, option),
          child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
        ),
    ],
  ),
);
