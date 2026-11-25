import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/core/widgets/logout_confirmation_dialog.dart';

void main() {
  runApp(
    ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const LogoutPreview(),
      ),
    ),
  );
}

class LogoutPreview extends StatelessWidget {
  const LogoutPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 36.h),
          children: [
            Text(
              'Profile',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 38.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 32.h),
            Container(
              height: 164.h,
              decoration: BoxDecoration(
                color: const Color(0xFFE9F6FC),
                borderRadius: BorderRadius.circular(28.r),
              ),
            ),
            SizedBox(height: 40.h),
            Text(
              'Manage account',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 25.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 18.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFFFF0F1),
                  foregroundColor: AppColors.danger,
                  child: const Icon(Icons.logout_rounded),
                ),
                title: Text(
                  'Logout',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => confirmLogout(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
