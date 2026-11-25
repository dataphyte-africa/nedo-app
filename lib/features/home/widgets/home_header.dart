import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_user_avatar.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.name, this.imageUrl});

  final String name;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppUserAvatar(size: 52, imageUrl: imageUrl),
        SizedBox(width: 10.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Ready to make your observation count?',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 15.sp,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
