import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a number, and is closed with it or with `null` if cancelled.
class const NumberDialog({
  super.key,
  required final String title,
  required final int initialValue,
}) extends StatefulWidget {
  static const _maxLength = 4;

  @override
  State<NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState() extends State<NumberDialog> {
  late final _text = TextEditingController(text: '${widget.initialValue}');

  @override
  void initState() {
    super.initState();
    // Typing replaces the number.
    _text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _text.text.length,
    );
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final number = int.tryParse(_text.text);
    if (number == null || number < 1) return;

    Navigator.pop(context, number);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: .number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(NumberDialog._maxLength),
        ],
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _submit, child: const Text('OK')),
      ],
    );
  }
}
