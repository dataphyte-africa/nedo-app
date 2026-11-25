import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_legal_notice.dart';
import '../widgets/auth_page_layout.dart';
import '../widgets/auth_support_prompt.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!(formKey.currentState?.validate() ?? false)) return;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(email.text.trim(), password.text);
      if (mounted) context.go('/home');
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).loading;

    return Scaffold(
      backgroundColor: Colors.white,
      body: AuthPageLayout(
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 40.h),
              SizedBox(height: 27.h),
              const AuthHeader(
                titlePrefix: 'Welcome to ',
                titleHighlight: 'NEDO',
                subtitle:
                    'Sign in to your account to continue your election\n'
                    'observation activities.',
              ),
              SizedBox(height: 38.h),
              AppTextField(
                label: 'Email Address',
                hintText: 'Input email',
                controller: email,
                required: true,
                showRequiredIndicator: false,
                labelAbove: true,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Email address is required'
                    : null,
              ),
              SizedBox(height: 25.h),
              AppTextField(
                label: 'Password',
                hintText: 'Enter your password',
                controller: password,
                required: true,
                showRequiredIndicator: false,
                labelAbove: true,
                obscureText: true,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                validator: (value) => value == null || value.isEmpty
                    ? 'Password is required'
                    : null,
              ),
              SizedBox(height: 8.h),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: loading
                      ? null
                      : () => context.push('/password/forgot'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Forgot Password?',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 28.h),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'Log in',
                  loading: loading,
                  onPressed: _submit,
                  height: 52,
                  borderRadius: 12,
                  elevation: 3,
                  shadowColor: Colors.black26,
                  disabledBackgroundColor: AppColors.primary,
                  disabledForegroundColor: Colors.white,
                  textStyle: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(height: 26.h),
              const AuthLegalNotice(),
              const Spacer(),
              const AuthSupportPrompt(),
            ],
          ),
        ),
      ),
    );
  }
}
