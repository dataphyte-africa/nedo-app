import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../models/questionnaire.dart';

class ElectionUpdateQuestionCard extends StatelessWidget {
  const ElectionUpdateQuestionCard({
    super.key,
    required this.number,
    required this.question,
    required this.answer,
    required this.onTap,
  });

  final int number;
  final QuestionnaireQuestion question;
  final QuestionnaireAnswerDraft? answer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final answered = answer?.hasAnswer == true;
    final saved = !answered && answer?.hasDraftContent == true;
    final status = answered
        ? 'Answered'
        : saved
        ? 'Saved question'
        : 'Not answered';
    final statusColor = saved ? const Color(0xFFF97316) : AppColors.muted;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          constraints: BoxConstraints(minHeight: 64.h),
          padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: const Color(0xFFEDF0F4)),
          ),
          child: Row(
            children: [
              _QuestionStatusIcon(
                number: number,
                answered: answered,
                saved: saved,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question.wording,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12.sp,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Icon(
                Icons.chevron_right_rounded,
                color: const Color(0xFF98A2B3),
                size: 28.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionStatusIcon extends StatelessWidget {
  const _QuestionStatusIcon({
    required this.number,
    required this.answered,
    required this.saved,
  });

  final int number;
  final bool answered;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    if (answered) {
      return Image.asset(
        'assets/images/auth/answered_question.png',
        width: 38.r,
        height: 38.r,
        fit: BoxFit.contain,
      );
    }

    return Container(
      width: 38.r,
      height: 38.r,
      decoration: BoxDecoration(
        color: answered
            ? const Color(0xFFEAF9EF)
            : saved
            ? const Color(0xFFFFF4E8)
            : const Color(0xFFF1F3F6),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: saved
          ? Icon(
              Icons.check_circle_rounded,
              color: const Color(0xFFF97316),
              size: 19.sp,
            )
          : Center(
              child: Text(
                number.toString().padLeft(2, '0'),
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
    );
  }
}
