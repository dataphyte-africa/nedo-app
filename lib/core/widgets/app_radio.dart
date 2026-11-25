import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';

class AppRadio extends StatelessWidget {
  const AppRadio({
    super.key,
    required this.selected,
    this.size = 20,
    this.activeColor = AppColors.primary,
    this.inactiveColor = const Color(0xFFCBD5E1),
  });

  final bool selected;
  final double size;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return Icon(
      selected
          ? Icons.radio_button_checked_rounded
          : Icons.radio_button_unchecked_rounded,
      color: selected ? activeColor : inactiveColor,
      size: size.sp,
    );
  }
}
