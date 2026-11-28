import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/media_picker.dart';

class ElectionPartyVoteRow extends StatelessWidget {
  const ElectionPartyVoteRow({
    super.key,
    required this.acronym,
    required this.name,
    required this.controller,
    required this.validator,
  });

  final String acronym;
  final String name;
  final TextEditingController controller;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    final color = switch (acronym.toUpperCase()) {
      'APC' => const Color(0xFF0284C7),
      'PDP' => const Color(0xFFF43F5E),
      'LP' => const Color(0xFF16A34A),
      _ => const Color(0xFFA855F7),
    };
    final background = color.withValues(alpha: .1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(7.r),
              ),
              child: Text(
                acronym,
                style: TextStyle(
                  color: color,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        AppTextField(
          label: 'Votes',
          controller: controller,
          required: true,
          labelAbove: false,
          hintText: '0',
          keyboardType: TextInputType.number,
          validator: validator,
        ),
      ],
    );
  }
}

class ElectionResultTotalsCard extends StatelessWidget {
  const ElectionResultTotalsCard({
    super.key,
    required this.partyVotes,
    required this.validVotes,
    this.error,
  });

  final int partyVotes;
  final int validVotes;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final mismatch = error != null;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFB9E5F8), width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: Row(
              children: [
                Expanded(child: _total('Party votes', partyVotes, mismatch)),
                Expanded(child: _total('Valid votes', validVotes, false)),
              ],
            ),
          ),
          if (mismatch)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              color: const Color(0xFFFFF4E5),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    size: 18.sp,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      'Party votes do not match valid votes',
                      style: TextStyle(
                        color: const Color(0xFFC2410C),
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _total(String label, int value, bool error) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
          ),
          TextSpan(
            text: _formatNumber(value),
            style: TextStyle(
              color: error ? AppColors.danger : AppColors.primary,
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int value) {
    final text = value.toString();
    final buffer = StringBuffer();
    for (var index = 0; index < text.length; index++) {
      if (index > 0 && (text.length - index) % 3 == 0) buffer.write(',');
      buffer.write(text[index]);
    }
    return buffer.toString();
  }
}

class ElectionResultSheetCard extends StatelessWidget {
  const ElectionResultSheetCard({
    super.key,
    required this.paths,
    required this.onChanged,
    this.required = true,
  });

  final List<String> paths;
  final ValueChanged<List<String>> onChanged;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Result sheet image${required ? '' : ' (optional)'}',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8.h),
        MediaPicker(
          paths: paths,
          maxMb: 5,
          maxFiles: 10,
          showImagePreviews: true,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class ElectionResultReviewCard extends StatelessWidget {
  const ElectionResultReviewCard({
    super.key,
    required this.title,
    required this.onEdit,
    required this.child,
  });

  final String title;
  final VoidCallback onEdit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 15.h, 14.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.primaryDark,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: Icon(Icons.edit_outlined, size: 18.sp),
                label: Text('Edit', style: TextStyle(fontSize: 14.sp)),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          child,
        ],
      ),
    );
  }
}

class ElectionResultReviewRow extends StatelessWidget {
  const ElectionResultReviewRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108.w,
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Align(
              alignment: Alignment.topRight,
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
