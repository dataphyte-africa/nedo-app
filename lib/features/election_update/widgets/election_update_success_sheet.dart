import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';

Future<void> showElectionUpdateSuccessSheet(
  BuildContext context, {
  required String reportTitle,
}) async {
  await showReportSuccessSheet(context, reportTitle: reportTitle);
}

Future<void> showReportSuccessSheet(
  BuildContext context, {
  required String reportTitle,
  String? reportLabel,
  String? successTitle,
  String? successMessage,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => ReportSuccessSheet(
      reportTitle: reportTitle,
      reportLabel: reportLabel,
      successTitle: successTitle,
      successMessage: successMessage,
    ),
  );
}

class ReportSuccessSheet extends StatelessWidget {
  const ReportSuccessSheet({
    super.key,
    required this.reportTitle,
    this.reportLabel,
    this.successTitle,
    this.successMessage,
  });

  final String reportTitle;
  final String? reportLabel;
  final String? successTitle;
  final String? successMessage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 40.r,
                height: 40.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFF4F4F4),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, size: 22.sp),
                ),
              ),
            ),
            SizedBox(height: 22.h),
            Image.asset(
              'assets/images/election_update_success.png',
              width: 180.w,
              height: 145.h,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 28.h),
            Text(
              successTitle ?? 'Report Submitted Successfully',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 22.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              successMessage ??
                  'You have successfully submitted your ${reportLabel ?? reportTitle.toLowerCase()} report. Thank you for documenting what matters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 15.sp,
                height: 1.45,
              ),
            ),
            SizedBox(height: 30.h),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: Size.fromHeight(52.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text('Done', style: TextStyle(fontSize: 15.sp)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
