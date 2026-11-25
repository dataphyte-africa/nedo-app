import 'package:flutter/material.dart';

import '../../app/theme.dart';

Future<String?> confirmAccountDeletion(BuildContext context) async {
  final passwordController = TextEditingController();
  String? passwordError;

  try {
    return await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          icon: const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.danger,
            size: 36,
          ),
          title: const Text('Delete account?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your account and all associated data will be permanently '
                'deleted. This action cannot be undone.',
              ),
              const SizedBox(height: 18),
              TextField(
                controller: passwordController,
                autofocus: true,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) {
                  if (passwordError != null) {
                    setDialogState(() => passwordError = null);
                  }
                },
                decoration: InputDecoration(
                  labelText: 'Current password',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  errorText: passwordError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () {
                if (passwordController.text.trim().isEmpty) {
                  setDialogState(
                    () => passwordError = 'Enter your current password.',
                  );
                  return;
                }
                Navigator.of(dialogContext).pop(passwordController.text);
              },
              icon: const Icon(Icons.delete_forever_rounded),
              label: const Text('Delete account'),
            ),
          ],
        ),
      ),
    );
  } finally {
    passwordController.dispose();
  }
}
