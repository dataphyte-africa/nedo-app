import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/app/widgets/app_navigation_bar.dart';
import 'package:election_contributor/features/profile/widgets/profile_components.dart';

void main() {
  runApp(
    ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const ProfilePreview(),
      ),
    ),
  );
}

class ProfilePreview extends StatelessWidget {
  const ProfilePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 28.h),
          children: [
            Text(
              'Profile',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 28.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 26.h),
            const ProfileHeroCard(
              name: 'Muhammad Jamiu',
              imageUrl: null,
              avatarAsset: 'assets/images/home/profile_avatar.png',
            ),
            SizedBox(height: 28.h),
            const ProfileSectionTitle('Observer details'),
            SizedBox(height: 14.h),
            ProfileDetailsCard(
              details: const [
                ProfileDetail(
                  label: 'Registration Area',
                  value: 'Balogun Alanamu Central',
                ),
                ProfileDetail(label: 'Email', value: 'adaeze@gmail.com'),
                ProfileDetail(label: 'State', value: 'Kwara'),
                ProfileDetail(label: 'LGA', value: 'Ilorin west'),
              ],
              onUpdate: () {},
            ),
            SizedBox(height: 28.h),
            const ProfileSectionTitle('Operations'),
            SizedBox(height: 14.h),
            ProfileActionGroup(
              items: [
                ProfileActionItem(
                  label: 'Account details',
                  icon: Icons.account_balance_wallet_outlined,
                  status: 'Pending',
                  onTap: () {},
                ),
                ProfileActionItem(
                  label: 'Kwara observers report',
                  icon: Icons.people_alt_outlined,
                  onTap: () {},
                ),
              ],
            ),
            SizedBox(height: 28.h),
            const ProfileSectionTitle('Manage account'),
            SizedBox(height: 14.h),
            ProfileActionGroup(
              items: [
                ProfileActionItem(
                  label: 'Change Password',
                  icon: Icons.lock_outline_rounded,
                  onTap: () {},
                ),
                ProfileActionItem(
                  label: 'Notifications settings',
                  icon: Icons.person_outline_rounded,
                  onTap: () {},
                ),
                ProfileActionItem(
                  label: 'Logout',
                  icon: Icons.logout_rounded,
                  iconColor: AppColors.danger,
                  iconBackground: Color(0xFFFFF0F1),
                  onTap: () {},
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: 3,
        onSelected: (_) {},
        imageUrl: null,
      ),
    );
  }
}
