import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_user_avatar.dart';

class ProfileHeroCard extends StatelessWidget {
  const ProfileHeroCard({
    super.key,
    required this.name,
    required this.imageUrl,
    this.avatarAsset,
    this.onAvatarTap,
    this.avatarUploading = false,
    this.subtitle = 'Election Observer',
  });

  final String name;
  final String? imageUrl;
  final String? avatarAsset;
  final VoidCallback? onAvatarTap;
  final bool avatarUploading;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96.h,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/home/observation_area_background.png',
              fit: BoxFit.cover,
            ),
            Positioned(
              left: 17.w,
              top: 15.h,
              child: Semantics(
                button: onAvatarTap != null,
                label: onAvatarTap == null ? null : 'Change profile photo',
                child: GestureDetector(
                  onTap: onAvatarTap,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: EdgeInsets.all(3.r),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: avatarAsset == null
                            ? AppUserAvatar(size: 60, imageUrl: imageUrl)
                            : ClipOval(
                                child: Image.asset(
                                  avatarAsset!,
                                  width: 60.r,
                                  height: 60.r,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                      if (onAvatarTap != null)
                        Positioned(
                          right: -2.r,
                          bottom: -1.r,
                          child: avatarUploading
                              ? Container(
                                  width: 24.r,
                                  height: 24.r,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: EdgeInsets.all(5.r),
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Image.asset(
                                  'assets/images/profile_camera.png',
                                  width: 24.r,
                                  height: 24.r,
                                  semanticLabel: 'Change profile photo',
                                ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 96.w,
              right: 12.w,
              top: 26.h,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w500,
                      height: 1.1,
                    ),
                  ),
                  SizedBox(height: 5.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: AppColors.muted,
        fontSize: 22.sp,
        fontWeight: FontWeight.w500,
        height: 1.1,
      ),
    );
  }
}

class ProfileDetailsCard extends StatelessWidget {
  const ProfileDetailsCard({
    super.key,
    required this.details,
    required this.onUpdate,
  });

  final List<ProfileDetail> details;
  final VoidCallback onUpdate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 15.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFE9EDF1)),
      ),
      child: Column(
        children: [
          for (final detail in details) ...[
            ProfileDetailRow(detail: detail),
            SizedBox(height: 18.h),
          ],
          SizedBox(
            width: double.infinity,
            height: 48.h,
            child: OutlinedButton.icon(
              onPressed: onUpdate,
              icon: Image.asset(
                'assets/images/profile/update_profile.png',
                width: 18.r,
                height: 18.r,
              ),
              label: Text(
                'Update Profile',
                style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w500),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: Color(0xFFDCE1E7)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileDetail {
  const ProfileDetail({required this.label, required this.value});

  final String label;
  final String value;
}

class ProfileDetailRow extends StatelessWidget {
  const ProfileDetailRow({super.key, required this.detail});

  final ProfileDetail detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: Text(
            detail.label,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 16.sp,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 7,
          child: Text(
            detail.value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class ProfileActionGroup extends StatelessWidget {
  const ProfileActionGroup({super.key, required this.items});

  final List<ProfileActionItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            ProfileActionRow(item: items[index]),
            if (index != items.length - 1) SizedBox(height: 6.h),
          ],
        ],
      ),
    );
  }
}

class ProfileActionItem {
  const ProfileActionItem({
    required this.label,
    required this.onTap,
    this.icon,
    this.iconAsset,
    this.status,
    this.iconColor = AppColors.muted,
    this.iconBackground = const Color(0xFFF1F3F6),
  }) : assert(icon != null || iconAsset != null);

  final String label;
  final IconData? icon;
  final String? iconAsset;
  final VoidCallback onTap;
  final String? status;
  final Color iconColor;
  final Color iconBackground;
}

class ProfileActionRow extends StatelessWidget {
  const ProfileActionRow({super.key, required this.item});

  final ProfileActionItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: SizedBox(
          height: 62.h,
          child: Row(
            children: [
              item.iconAsset == null
                  ? Container(
                      width: 38.r,
                      height: 38.r,
                      decoration: BoxDecoration(
                        color: item.iconBackground,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        item.icon,
                        color: item.iconColor,
                        size: 23.sp,
                      ),
                    )
                  : Image.asset(
                      item.iconAsset!,
                      width: 32.r,
                      height: 32.r,
                      fit: BoxFit.contain,
                    ),
              SizedBox(width: 14.w),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (item.status != null) ...[
                ProfileStatusPill(item.status!),
                SizedBox(width: 12.w),
              ],
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 28.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileStatusPill extends StatelessWidget {
  const ProfileStatusPill(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E7),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: const Color(0xFFF97316),
          fontSize: 13.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
