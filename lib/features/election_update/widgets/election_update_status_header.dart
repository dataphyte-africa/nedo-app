import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';

class ElectionUpdateStatusHeader extends StatelessWidget {
  const ElectionUpdateStatusHeader({
    super.key,
    required this.title,
    required this.answered,
    required this.total,
    required this.onBack,
    this.showCountdown = true,
  });

  final String title;
  final int answered;
  final int total;
  final VoidCallback onBack;
  final bool showCountdown;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeaderBackButton(onPressed: onBack),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: 1.h),
            child: Column(
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
                SizedBox(height: 3.h),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$answered/$total answered',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.sp,
                        ),
                      ),
                      if (showCountdown) ...[
                        TextSpan(
                          text: '  •  ',
                          style: TextStyle(
                            color: AppColors.border,
                            fontSize: 13.sp,
                          ),
                        ),
                        TextSpan(
                          text: '08',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: ' hr : ',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.sp,
                          ),
                        ),
                        TextSpan(
                          text: '45',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: ' min : ',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.sp,
                          ),
                        ),
                        TextSpan(
                          text: '30',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: ' sec',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13.sp,
                          ),
                        ),
                      ],
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 42.r),
      ],
    );
  }
}

class _HeaderBackButton extends StatelessWidget {
  const _HeaderBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12.r),
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: .08),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12.r),
        child: SizedBox(
          width: 42.r,
          height: 42.r,
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.text,
            size: 18.sp,
          ),
        ),
      ),
    );
  }
}
