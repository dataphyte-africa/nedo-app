import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/storage/shared_prefs_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_logo.dart';
import '../providers/auth_provider.dart';

class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key});

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  final _biometricService = BiometricService();
  bool loading = false;
  bool biometricAvailable = false;
  bool checkingBiometric = true;
  bool didAutoPrompt = false;

  @override
  void initState() {
    super.initState();
    _prepareBiometricPrompt();
  }

  Future<void> _prepareBiometricPrompt() async {
    final canUse = await _biometricService.canUseBiometrics;
    if (!mounted) return;
    setState(() {
      biometricAvailable = canUse;
      checkingBiometric = false;
    });
    if (canUse && !didAutoPrompt) {
      didAutoPrompt = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _unlock();
      });
    }
  }

  Future<void> _unlock() async {
    if (loading) return;
    setState(() => loading = true);
    final ok = await _biometricService.authenticate();
    if (!mounted) return;
    setState(() => loading = false);
    if (ok) context.go('/home');
  }

  Future<void> _logout() async {
    if (loading) return;
    setState(() => loading = true);
    await ref.read(authControllerProvider.notifier).logout();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = SharedPrefsService.user;
    final name = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Contributor';
    final contact = user?.email.trim().isNotEmpty == true
        ? _maskEmail(user!.email.trim())
        : _maskPhone(user?.phone.trim() ?? '');
    final biometricAsset = defaultTargetPlatform == TargetPlatform.iOS
        ? 'assets/images/auth/biometric_face.png'
        : 'assets/images/auth/biometric_fingerprint.png';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 24.h),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    SizedBox(width: 92.w, height: 34.h, child: const AppLogo()),
                    SizedBox(height: 66.h),
                    _UnlockProfileAvatar(
                      name: name,
                      imageUrl: user?.profileImageUrl,
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (contact.isNotEmpty) ...[
                      SizedBox(height: 4.h),
                      Text(
                        contact,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 14.sp,
                        ),
                      ),
                    ],
                    SizedBox(height: 64.h),
                    Image.asset(
                      biometricAsset,
                      width: 82.r,
                      height: 82.r,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      'login using your biometric method',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
                    ),
                    SizedBox(height: 32.h),
                    AppButton(
                      label: biometricAvailable
                          ? 'Verify fingerprint'
                          : 'Login with password',
                      loading: loading || checkingBiometric,
                      elevation: 4,
                      shadowColor: AppColors.primary.withValues(alpha: .28),
                      onPressed: checkingBiometric
                          ? null
                          : biometricAvailable
                          ? _unlock
                          : () => context.go('/login'),
                    ),
                    SizedBox(height: 280.h),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _UnlockLink(label: 'Logout', onTap: _logout),
                        Container(
                          width: 1,
                          height: 16.h,
                          margin: EdgeInsets.symmetric(horizontal: 10.w),
                          color: const Color(0xFFE2E8F0),
                        ),
                        _UnlockLink(
                          label: 'Login with password',
                          onTap: () => context.go('/login'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _UnlockProfileAvatar extends StatelessWidget {
  const _UnlockProfileAvatar({required this.name, this.imageUrl});

  final String name;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final normalizedUrl = imageUrl?.trim();
    return Container(
      width: 78.r,
      height: 78.r,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
      ),
      child: normalizedUrl == null || normalizedUrl.isEmpty
          ? _InitialsAvatar(initials: _initials(name))
          : Image.network(
              normalizedUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  _InitialsAvatar(initials: _initials(name)),
            ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0284C7), Color(0xFF075985)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _UnlockLink extends StatelessWidget {
  const _UnlockLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 4.h),
        child: Text(
          label,
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return 'C';
  if (words.length == 1) {
    final word = words.first;
    return word.substring(0, word.length > 1 ? 2 : 1).toUpperCase();
  }
  return '${words.first[0]}${words.last[0]}'.toUpperCase();
}

String _maskEmail(String email) {
  final at = email.indexOf('@');
  if (at <= 0) return email;
  final visible = email.substring(0, at > 3 ? 3 : at);
  return '$visible*******${email.substring(at)}';
}

String _maskPhone(String phone) {
  if (phone.length <= 4) return phone;
  return '${List.filled(phone.length - 4, '*').join()}${phone.substring(phone.length - 4)}';
}
