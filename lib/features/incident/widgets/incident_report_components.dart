import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/media_picker.dart';
import '../../../core/widgets/app_radio.dart';

class IncidentLocationToggle extends StatelessWidget {
  const IncidentLocationToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _choice('Polling Unit')),
        SizedBox(width: 12.w),
        Expanded(child: _choice('Registration Area')),
      ],
    );
  }

  Widget _choice(String label) {
    final selected = value == label;
    return InkWell(
      onTap: () => onChanged(label),
      borderRadius: BorderRadius.circular(18.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 62.h,
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE5F4FB) : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            AppRadio(
              selected: selected,
              size: 23,
              activeColor: AppColors.primary,
              inactiveColor: AppColors.border,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? AppColors.primary : AppColors.text,
                  fontSize: 14.sp,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class IncidentReportSelectField extends StatelessWidget {
  const IncidentReportSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onTap,
    this.highlighted = false,
    this.insideLabel = true,
  });

  final String label;
  final String? value;
  final String placeholder;
  final VoidCallback? onTap;
  final bool highlighted;
  final bool insideLabel;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          12.w,
          insideLabel ? 10.h : 14.h,
          12.w,
          insideLabel ? 12.h : 14.h,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: highlighted ? const Color(0xFFB9E5F8) : AppColors.border,
            width: highlighted ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (insideLabel) ...[
                    Text(
                      label,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 6.h),
                  ],
                  Text(
                    value?.isNotEmpty == true ? value! : placeholder,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: value?.isNotEmpty == true
                          ? AppColors.text
                          : const Color(0xFF94A3B8),
                      fontSize: 15.sp,
                      fontWeight: value?.isNotEmpty == true
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class IncidentReviewCard extends StatelessWidget {
  const IncidentReviewCard({
    super.key,
    required this.title,
    this.onEdit,
    required this.child,
  });

  final String title;
  final VoidCallback? onEdit;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 15.h, 14.w, 16.h),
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
              if (onEdit != null)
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

class IncidentReviewRow extends StatelessWidget {
  const IncidentReviewRow({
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
            width: 112.w,
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 14.sp,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class IncidentSupportingDocuments extends StatelessWidget {
  const IncidentSupportingDocuments({
    super.key,
    required this.media,
    required this.onChanged,
    this.requiredMedia = false,
    this.onEdit,
  });

  final List<String> media;
  final ValueChanged<List<String>> onChanged;
  final bool requiredMedia;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return IncidentReviewCard(
      title: 'Supporting document',
      onEdit: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaPicker(
            paths: media,
            maxMb: 20,
            allowVideo: true,
            showImagePreviews: true,
            gridPreviews: true,
            onChanged: onChanged,
          ),
          if (media.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 10.h),
              child: Text(
                requiredMedia
                    ? 'Add at least one photo or video before submitting.'
                    : 'Add photos or videos that support your report (optional).',
                style: TextStyle(color: AppColors.muted, fontSize: 13.sp),
              ),
            ),
        ],
      ),
    );
  }
}

class IncidentReportActionBar extends StatelessWidget {
  const IncidentReportActionBar({
    super.key,
    required this.onPrevious,
    required this.onPrimary,
    required this.primaryLabel,
    this.primaryLoading = false,
    this.primaryEnabled = true,
    this.previousEnabled = true,
  });

  final VoidCallback onPrevious;
  final VoidCallback onPrimary;
  final String primaryLabel;
  final bool primaryLoading;
  final bool primaryEnabled;
  final bool previousEnabled;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 16.h),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE8ECF0))),
        ),
        child: Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Previous',
                icon: Icons.chevron_left_rounded,
                secondary: true,
                onPressed: previousEnabled ? onPrevious : null,
                height: 52,
                borderRadius: 14,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _TrailingActionButton(
                label: primaryLabel,
                onPressed: primaryEnabled ? onPrimary : null,
                loading: primaryLoading,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrailingActionButton extends StatelessWidget {
  const _TrailingActionButton({
    required this.label,
    required this.onPressed,
    required this.loading,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        minimumSize: Size.fromHeight(52.h),
        elevation: 4,
        shadowColor: AppColors.primary.withValues(alpha: .24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14.r),
        ),
      ),
      child: loading
          ? SizedBox(
              height: 20.r,
              width: 20.r,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 15.sp),
                  ),
                ),
                SizedBox(width: 4.w),
                Icon(Icons.chevron_right_rounded, size: 22.sp),
              ],
            ),
    );
  }
}
