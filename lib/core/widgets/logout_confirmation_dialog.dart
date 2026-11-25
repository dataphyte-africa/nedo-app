import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';

Future<bool> confirmLogout(BuildContext context) async {
  return await showGeneralDialog<bool>(
        context: context,
        barrierLabel: 'Log out confirmation',
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: .18),
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) {
          return Stack(
            children: [
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: const SizedBox.expand(),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: LogoutConfirmationSheet(
                  onClose: () => Navigator.of(context).pop(false),
                  onConfirm: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ) ??
      false;
}

class LogoutConfirmationSheet extends StatelessWidget {
  const LogoutConfirmationSheet({
    super.key,
    required this.onClose,
    required this.onConfirm,
  });

  final VoidCallback onClose;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 24.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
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
                    onPressed: onClose,
                    icon: Icon(Icons.close_rounded, size: 22.sp),
                  ),
                ),
              ),
              SizedBox(height: 18.h),
              const _LogoutArtwork(),
              SizedBox(height: 26.h),
              Text(
                'Log out',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                'Are you sure you want to logout from this account?\n'
                'You will have to pass through login process next time',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 17.sp,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 30.h),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: Colors.white,
                    minimumSize: Size.fromHeight(58.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                  child: Text(
                    'Log out',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LogoutArtwork extends StatelessWidget {
  const _LogoutArtwork();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 164.r,
      height: 164.r,
      decoration: const BoxDecoration(
        color: Color(0xFFFFF0F1),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 132.r,
        height: 132.r,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7F7),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 7),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.logout_rounded, color: AppColors.danger, size: 66.r),
      ),
    );
  }
}
