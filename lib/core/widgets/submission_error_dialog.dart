import 'package:flutter/material.dart';

Future<void> showSubmissionErrorDialog(BuildContext context, String message) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope<void>(
      canPop: false,
      child: AlertDialog(
        title: const Text('Unable to submit'),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    ),
  );
}
