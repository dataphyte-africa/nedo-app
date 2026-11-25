import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';

class IncidentReportStageHeader extends StatelessWidget {
  const IncidentReportStageHeader({
    super.key,
    required this.title,
    required this.step,
    required this.totalSteps,
    required this.onBack,
  });

  final String title;
  final int step;
  final int totalSteps;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StageBackButton(onPressed: onBack),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 2.h),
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
                    SizedBox(height: 4.h),
                    Text(
                      'Step $step of $totalSteps',
                      style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: 42.r),
          ],
        ),
        SizedBox(height: 16.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(999.r),
          child: LinearProgressIndicator(
            value: step / totalSteps,
            minHeight: 8.h,
            backgroundColor: const Color(0xFFE1E5EA),
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _StageBackButton extends StatelessWidget {
  const _StageBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          height: 42.r,
          width: 42.r,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .04),
                blurRadius: 10.r,
                offset: Offset(0, 4.h),
              ),
            ],
          ),
          child: Icon(Icons.chevron_left_rounded, size: 25.sp),
        ),
      ),
    );
  }
}
