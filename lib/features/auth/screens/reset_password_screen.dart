import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../providers/auth_provider.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.initialEmail});

  final String initialEmail;

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _otp = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    _otp.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_password.text != _confirmPassword.text) {
      AppToast.error(context, 'Passwords do not match.');
      return;
    }
    try {
      final message = await ref
          .read(authControllerProvider.notifier)
          .resetPassword(
            email: _email.text.trim(),
            otp: _otp.text.trim(),
            password: _password.text,
            passwordConfirmation: _confirmPassword.text,
          );
      if (!mounted) return;
      AppToast.success(context, message);
      context.go('/login');
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).loading;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Enter reset code')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
            children: [
              const Text(
                'Enter the code sent to your email and choose a new password.',
                style: TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 24),
              AppTextField(
                label: 'Email',
                controller: _email,
                required: true,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'OTP code',
                controller: _otp,
                required: true,
                keyboardType: TextInputType.number,
                validator: (value) {
                  final otp = value?.trim() ?? '';
                  if (otp.isEmpty) return 'Required';
                  if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
                    return 'Enter the 6-digit code';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'New password',
                controller: _password,
                required: true,
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  if (value.length < 8) {
                    return 'Password must be at least 8 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Confirm new password',
                controller: _confirmPassword,
                required: true,
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  if (value != _password.text) return 'Passwords do not match';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Reset password',
                icon: Icons.lock_reset_rounded,
                loading: loading,
                onPressed: loading ? null : _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
