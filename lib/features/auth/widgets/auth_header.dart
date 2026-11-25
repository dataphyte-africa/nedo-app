import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_logo.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    required this.titlePrefix,
    required this.titleHighlight,
    required this.subtitle,
    this.logoWidth = 86,
    this.logoHeight = 31,
  });

  final String titlePrefix;
  final String titleHighlight;
  final String subtitle;
  final double logoWidth;
  final double logoHeight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppLogo(width: logoWidth.w, height: logoHeight.h),
        SizedBox(height: 23.h),
        Text.rich(
          TextSpan(
            style: TextStyle(
              color: AppColors.text,
              fontSize: 30.sp,
              fontWeight: FontWeight.w700,
              height: 1.15,
              letterSpacing: -0.4,
            ),
            children: [
              TextSpan(text: titlePrefix),
              TextSpan(
                text: titleHighlight,
                style: const TextStyle(color: AppColors.primary),
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          subtitle,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 16.sp,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
