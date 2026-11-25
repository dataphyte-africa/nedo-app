import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';

Future<bool> confirmSubmission(
  BuildContext context, {
  required String submissionName,
}) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) =>
        SubmissionConfirmationSheet(submissionName: submissionName),
  );
  return confirmed ?? false;
}

class SubmissionConfirmationSheet extends StatelessWidget {
  const SubmissionConfirmationSheet({super.key, required this.submissionName});

  final String submissionName;

  @override
  Widget build(BuildContext context) {
    final copy = _submissionCopy(submissionName);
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
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, size: 22.sp),
                ),
              ),
            ),
            SizedBox(height: 18.h),
            const _SubmissionWarningIcon(),
            SizedBox(height: 28.h),
            Text(
              copy.title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 24.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              copy.message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 16.sp,
                height: 1.45,
              ),
            ),
            SizedBox(height: 30.h),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: Size.fromHeight(52.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text(copy.button, style: TextStyle(fontSize: 16.sp)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionWarningIcon extends StatelessWidget {
  const _SubmissionWarningIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130.r,
      height: 130.r,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 130.r,
            height: 130.r,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF5E8),
              shape: BoxShape.circle,
            ),
          ),
          Container(
            width: 88.r,
            height: 88.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
          Container(
            width: 46.r,
            height: 52.r,
            decoration: BoxDecoration(
              color: const Color(0xFFFF7918),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Icon(
              Icons.priority_high_rounded,
              color: Colors.white,
              size: 34.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionCopy {
  const _SubmissionCopy({
    required this.title,
    required this.message,
    required this.button,
  });

  final String title;
  final String message;
  final String button;
}

_SubmissionCopy _submissionCopy(String submissionName) {
  final normalized = submissionName.trim().toLowerCase();
  if (normalized.contains('update')) {
    return const _SubmissionCopy(
      title: 'Submit Update',
      message:
          "You are about to submit your election update,\nyou can't edit update after submission",
      button: 'Submit update',
    );
  }
  if (normalized.contains('result')) {
    return const _SubmissionCopy(
      title: 'Submit Result',
      message:
          "You are about to submit your election result,\nyou can't edit result after submission",
      button: 'Submit result',
    );
  }
  return const _SubmissionCopy(
    title: 'Submit Incident Report',
    message:
        "You are about to submit your incident report,\nyou can't edit report after submission",
    button: 'Submit report',
  );
}
