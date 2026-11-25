import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_radio.dart';

class ElectionUpdateAnswerOption extends StatelessWidget {
  const ElectionUpdateAnswerOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFE6F5FC) : Colors.white,
      borderRadius: BorderRadius.circular(14.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14.r),
        child: Container(
          height: 52.h,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: selected ? AppColors.primary : const Color(0xFFE1E5EA),
              width: selected ? 1.2 : 1,
            ),
          ),
          child: Row(
            children: [
              AppRadio(
                selected: selected,
                activeColor: AppColors.primary,
                inactiveColor: const Color(0xFFCBD5E1),
              ),
              SizedBox(width: 8.w),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.primaryDark : AppColors.text,
                  fontSize: 14.sp,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
