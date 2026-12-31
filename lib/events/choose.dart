import 'package:material_ui/material_ui.dart';

/// Lets the user choose one of some options, which are shown by their texts.
///
/// An option can also have one of the [descriptions] below its text.
///
/// Returns `null` if it was cancelled.
Future<T?> choose<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
  Map<T, String> descriptions = const {},
}) => showDialog<T>(
  context: context,
  builder: (context) {
    final theme = Theme.of(context);

    return SimpleDialog(
      title: Text(title),
      children: [
        for (final MapEntry(key: option, value: text) in options.entries)
          SimpleDialogOption(
            padding: const .symmetric(horizontal: 24, vertical: 14),
            onPressed: () => Navigator.pop(context, option),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(text, style: theme.textTheme.bodyLarge),
                if (descriptions[option] case final description?)
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  },
);
