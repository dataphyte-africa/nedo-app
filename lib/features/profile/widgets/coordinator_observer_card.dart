import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_user_avatar.dart';
import '../models/coordinator_observer.dart';

class CoordinatorObserverCard extends StatelessWidget {
  const CoordinatorObserverCard({
    super.key,
    required this.observer,
    this.onTap,
  });

  final CoordinatorObserver observer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      height: 70.h,
      padding: EdgeInsets.symmetric(horizontal: 14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE9EDF1)),
      ),
      child: Row(
        children: [
          AppUserAvatar(size: 42, imageUrl: observer.profileImageUrl),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  observer.name.isEmpty ? 'Observer' : observer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 3.h),
                Row(
                  children: [
                    Text(
                      '${observer.contributionsCount} contributions',
                      style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
                    ),
                    Container(
                      width: 6.r,
                      height: 6.r,
                      margin: EdgeInsets.symmetric(horizontal: 9.w),
                      decoration: const BoxDecoration(
                        color: Color(0xFFDDE1E6),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        observer.registrationArea.isEmpty
                            ? 'Registration area unavailable'
                            : observer.registrationArea,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: card,
      ),
    );
  }
}

class CoordinatorObserversError extends StatelessWidget {
  const CoordinatorObserversError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(top: 42.h, bottom: 14.h),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    );
  }
}
