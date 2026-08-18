import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../auth/providers/auth_provider.dart';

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
      final message = await ref
          .read(authControllerProvider.notifier)
          .updatePassword(
            currentPassword: _currentPassword.text,
            password: _newPassword.text,
            passwordConfirmation: _confirmPassword.text,
          );
      if (!mounted) return;
      AppToast.success(context, message);
      context.pop();
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    }
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).loading;
    return Scaffold(
      appBar: AppBar(title: const Text('Change password')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            children: [
              const Text(
                'Enter your current password, then choose a new password.',
                style: TextStyle(color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 24),
              AppTextField(
                label: 'Current password',
                controller: _currentPassword,
                required: true,
                obscureText: true,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'New password',
                controller: _newPassword,
                required: true,
                obscureText: true,
                validator: _passwordValidator,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Confirm new password',
                controller: _confirmPassword,
                required: true,
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  if (value != _newPassword.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Update password',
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
