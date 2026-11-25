import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/success_bottom_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../widgets/profile_page_header.dart';

class UpdatePasswordScreen extends ConsumerStatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  ConsumerState<UpdatePasswordScreen> createState() =>
      _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends ConsumerState<UpdatePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updatePassword(
            currentPassword: _currentPassword.text,
            password: _newPassword.text,
            passwordConfirmation: _confirmPassword.text,
          );
      if (!mounted) return;
      await showSuccessBottomSheet(
        context,
        title: 'Password Changed successful!',
        message: 'You have successfully changed your password',
      );
      if (!mounted) return;
      context.pop();
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    }
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    if (value == _currentPassword.text) {
      return 'New password must differ from current password';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).loading;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 0),
                child: ProfilePageHeader(
                  title: 'Change Password',
                  onBack: context.pop,
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(24.w, 36.h, 24.w, 28.h),
                  children: [
                    Text(
                      'Input your password',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 30.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      'To confirm this action is taken by you, Input\n'
                      'your password to proceed',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 16.sp,
                        height: 1.45,
                      ),
                    ),
                    SizedBox(height: 34.h),
                    AppTextField(
                      label: 'Current Password',
                      controller: _currentPassword,
                      required: true,
                      showRequiredIndicator: false,
                      labelAbove: true,
                      hintText: 'Input Password',
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: 24.h),
                    AppTextField(
                      label: 'Password',
                      controller: _newPassword,
                      required: true,
                      showRequiredIndicator: false,
                      labelAbove: true,
                      hintText: 'Input Password',
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      validator: _passwordValidator,
                    ),
                    SizedBox(height: 24.h),
                    AppTextField(
                      label: 'Confirm Password',
                      controller: _confirmPassword,
                      required: true,
                      showRequiredIndicator: false,
                      labelAbove: true,
                      hintText: 'Input Password',
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      validator: (value) {
                        if (value == null || value.isEmpty) return 'Required';
                        if (value != _newPassword.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 22.h),
          child: AppButton(
            label: 'Change password',
            loading: loading,
            onPressed: loading ? null : _submit,
            height: 52,
            borderRadius: 14,
            elevation: 5,
            shadowColor: AppColors.primary.withValues(alpha: .25),
          ),
        ),
      ),
    );
  }
}
