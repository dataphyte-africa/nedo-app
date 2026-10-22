import 'package:flutter/material.dart';

import '../../app/theme.dart';

Future<bool> confirmAccountDeletion(BuildContext context) async {
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.danger,
            size: 36,
          ),
          title: const Text('Delete account?'),
          content: const Text(
            'Your account and all associated data will be permanently deleted. '
            'This action cannot be undone, and you will be logged out immediately.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.of(context).pop(true),
              icon: const Icon(Icons.delete_forever_rounded),
              label: const Text('Delete account'),
            ),
          ],
        ),
      ) ??
      false;
}
