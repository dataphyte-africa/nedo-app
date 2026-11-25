import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/services/local_data_sync_service.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/logout_confirmation_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../widgets/profile_components.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _refreshing = false;
  bool _uploadingProfileImage = false;

  Future<void> _pickAndUploadProfileImage() async {
    if (_uploadingProfileImage) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      setState(() => _uploadingProfileImage = true);
      await ref.read(authControllerProvider.notifier).updateProfile({
        'profile_image': await MultipartFile.fromFile(
          picked.path,
          filename: picked.name,
        ),
      });
      if (mounted) {
        AppToast.success(context, 'Profile photo updated successfully.');
      }
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _uploadingProfileImage = false);
    }
  }

  Future<void> _refreshProfile() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await ref.read(localDataSyncServiceProvider).syncNow();
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await confirmLogout(context);
    if (!confirmed || !mounted) return;
    await ref.read(authControllerProvider.notifier).logout();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final name = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName
        : 'Contributor';
    final registrationArea = user?.registrationArea.trim().isNotEmpty == true
        ? user!.registrationArea
        : user?.pollingUnit.trim().isNotEmpty == true
        ? user!.pollingUnit
        : '-';
    final stateName = user?.state.trim().isNotEmpty == true
        ? user!.state
        : 'State';
    final coordinationState = user?.coordinationState.trim().isNotEmpty == true
        ? user!.coordinationState
        : stateName;
    final profileSubtitle = user?.isStateCoordinator == true
        ? 'State Coordination ($coordinationState)'
        : 'Election Observer';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _refreshProfile,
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
              ProfileHeroCard(
                name: name,
                imageUrl: user?.profileImageUrl,
                subtitle: profileSubtitle,
                onAvatarTap: _pickAndUploadProfileImage,
                avatarUploading: _uploadingProfileImage,
              ),
              SizedBox(height: 28.h),
              const ProfileSectionTitle('Observer details'),
              SizedBox(height: 14.h),
              ProfileDetailsCard(
                details: [
                  ProfileDetail(
                    label: 'Registration Area',
                    value: registrationArea,
                  ),
                  ProfileDetail(label: 'Email', value: user?.email ?? '-'),
                  ProfileDetail(label: 'State', value: user?.state ?? '-'),
                  ProfileDetail(label: 'LGA', value: user?.lga ?? '-'),
                ],
                onUpdate: () => context.push('/profile/edit'),
              ),
              SizedBox(height: 28.h),
              const ProfileSectionTitle('Operations'),
              SizedBox(height: 14.h),
              ProfileActionGroup(
                items: [
                  ProfileActionItem(
                    label: 'Account details',
                    icon: Icons.account_balance_wallet_outlined,
                    status: user?.bankAccount == null ? 'Pending' : null,
                    onTap: () => context.push('/profile/account-details'),
                  ),
                  ProfileActionItem(
                    label: user?.isStateCoordinator == true
                        ? 'State Coordination ($coordinationState)'
                        : '$stateName observers report',
                    icon: Icons.people_alt_outlined,
                    onTap: () => context.push('/profile/state-coordination'),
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
                    onTap: () => context.push('/profile/password'),
                  ),
                  ProfileActionItem(
                    label: 'Notifications settings',
                    icon: Icons.person_outline_rounded,
                    onTap: () => AppToast.info(
                      context,
                      'Notification settings will be available soon.',
                    ),
                  ),
                  ProfileActionItem(
                    label: 'Logout',
                    icon: Icons.logout_rounded,
                    iconColor: AppColors.danger,
                    iconBackground: const Color(0xFFFFF0F1),
                    onTap: _logout,
                  ),
                ],
              ),
              if (_refreshing) ...[
                SizedBox(height: 16.h),
                const Center(child: CircularProgressIndicator()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
