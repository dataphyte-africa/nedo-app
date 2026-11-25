import 'package:flutter/material.dart';

import '../../../app/theme.dart';

class AuthLegalNotice extends StatelessWidget {
  const AuthLegalNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: double.infinity,
      child: Text.rich(
        TextSpan(
          style: TextStyle(color: AppColors.text, fontSize: 16, height: 1.45),
          children: [
            TextSpan(text: 'By Signing up, you agree to our '),
            TextSpan(
              text: 'terms of\nservices',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
