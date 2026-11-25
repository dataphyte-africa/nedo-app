import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class AuthSupportPrompt extends StatelessWidget {
  const AuthSupportPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      child: Text.rich(
        TextSpan(
          style: TextStyle(color: AppColors.muted, fontSize: 16),
          children: [
            TextSpan(text: 'Need help? '),
            TextSpan(
              text: 'Contact support',
              style: TextStyle(color: AppColors.primary),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
