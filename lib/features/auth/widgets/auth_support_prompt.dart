import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_toast.dart';

const authSupportEmail = 'partners@dataphyte.org';

class AuthSupportPrompt extends StatelessWidget {
  const AuthSupportPrompt({super.key});

  Future<void> _contactSupport(BuildContext context) async {
    final uri = Uri(scheme: 'mailto', path: authSupportEmail);
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      AppToast.error(context, 'Unable to open your email app.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: () => _contactSupport(context),
        child: Text.rich(
          TextSpan(
            style: const TextStyle(color: AppColors.muted, fontSize: 16),
            children: const [
              TextSpan(text: 'Need help? '),
              TextSpan(
                text: 'Contact support',
                style: TextStyle(color: AppColors.primary),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
