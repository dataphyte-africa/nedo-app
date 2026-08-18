import 'package:flutter/material.dart';

import '../../app/theme.dart';

Future<bool> confirmSubmission(
  BuildContext context, {
  required String submissionName,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(
        Icons.cloud_upload_rounded,
        color: AppColors.primary,
        size: 36,
      ),
      title: Text('Submit $submissionName?'),
      content: Text(
        'Are you sure you want to submit this $submissionName? Please review your information before continuing.',
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.check_rounded),
          label: const Text('Submit'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
