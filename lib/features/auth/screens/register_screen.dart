import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/models/location_option.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../providers/auth_provider.dart';
import '../providers/location_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final formKey = GlobalKey<FormState>();
  final fullName = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  int currentStep = 0;
  String? gender;
  String? state;
  int? stateId;
  String? lga;
  int? lgaId;
  String? ra;
  int? registrationAreaId;

  bool get _canSubmit =>
      fullName.text.trim().isNotEmpty &&
      email.text.trim().isNotEmpty &&
      phone.text.trim().isNotEmpty &&
      gender != null &&
      stateId != null &&
      lgaId != null &&
      registrationAreaId != null &&
      password.text.isNotEmpty &&
      confirmPassword.text.isNotEmpty;

  bool get _canContinue {
    switch (currentStep) {
      case 0:
        return stateId != null && lgaId != null && registrationAreaId != null;
      case 1:
        return password.text.isNotEmpty && confirmPassword.text.isNotEmpty;
      case 2:
        return _canSubmit;
      default:
        return false;
    }
  }

  @override
  void initState() {
    super.initState();
    fullName.addListener(_refresh);
    email.addListener(_refresh);
    phone.addListener(_refresh);
    password.addListener(_refresh);
    confirmPassword.addListener(_refresh);
  }

  @override
  void dispose() {
    fullName
      ..removeListener(_refresh)
      ..dispose();
    email
      ..removeListener(_refresh)
      ..dispose();
    phone
      ..removeListener(_refresh)
      ..dispose();
    password
      ..removeListener(_refresh)
      ..dispose();
    confirmPassword
      ..removeListener(_refresh)
      ..dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  LocationOption? _findOption(List<LocationOption> options, String? name) {
    for (final option in options) {
      if (option.name == name) return option;
    }
    return null;
  }

  void _resetLgaAndRegistrationArea() {
    lga = null;
    lgaId = null;
    _resetRegistrationArea();
  }

  void _resetRegistrationArea() {
    ra = null;
    registrationAreaId = null;
  }

  void _nextStep() {
    if (!_canContinue) return;
    if (currentStep == 1 && password.text != confirmPassword.text) {
      AppToast.error(context, 'Passwords do not match.');
      return;
    }
    setState(() => currentStep += 1);
  }

  void _previousStep() {
    if (currentStep == 0) return;
    setState(() => currentStep -= 1);
  }

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }
    if (!formKey.currentState!.validate()) {
      return;
    }
    if (password.text != confirmPassword.text) {
      AppToast.error(context, 'Passwords do not match.');
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).register({
        'name': fullName.text.trim(),
        'email': email.text.trim(),
        'password': password.text,
        'password_confirmation': confirmPassword.text,
        'state_id': stateId.toString(),
        'lga_id': lgaId.toString(),
        'registration_area_id': registrationAreaId.toString(),
        'phone_number': phone.text.trim(),
        'gender': gender?.toLowerCase(),
      });

      if (mounted) {
        AppToast.success(context, 'Account created successfully.');
        context.go('/home');
      }
    } catch (error) {
      if (mounted) {
        AppToast.error(context, errorMessage(error));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).loading;
    final statesAsync = ref.watch(statesProvider);
    final lgasAsync = ref.watch(lgasProvider(stateId));
    final registrationAreasAsync = ref.watch(registrationAreasProvider(lgaId));
    final stateOptions = statesAsync.valueOrNull ?? const <LocationOption>[];
    final lgaOptions = lgasAsync.valueOrNull ?? const <LocationOption>[];
    final registrationAreaOptions =
        registrationAreasAsync.valueOrNull ?? const <LocationOption>[];
    final stateNames = stateOptions.map((item) => item.name).toList();
    final lgaNames = lgaOptions.map((item) => item.name).toList();
    final registrationAreaNames = registrationAreaOptions
        .map((item) => item.name)
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
                child: _RegisterStepTracker(currentStep: currentStep),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        switch (currentStep) {
                          0 => 'Assigned location',
                          1 => 'Security',
                          _ => 'Contributor profile',
                        },
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppColors.text,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        switch (currentStep) {
                          0 =>
                            'Choose the area you will report from during elections.',
                          1 =>
                            'Create a password for this contributor account.',
                          _ =>
                            'Enter your name and contact details last so any duplicate email or phone error is easy to fix.',
                        },
                        style: const TextStyle(
                          color: AppColors.muted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (currentStep == 0) ...[
                        AppDropdown(
                          label: statesAsync.isLoading
                              ? 'Loading states'
                              : 'State of residence',
                          items: stateNames,
                          value: state,
                          required: true,
                          onChanged:
                              statesAsync.isLoading ||
                                  statesAsync.hasError ||
                                  stateNames.isEmpty
                              ? null
                              : (value) => setState(() {
                                  state = value;
                                  stateId = _findOption(
                                    stateOptions,
                                    value,
                                  )?.id;
                                  _resetLgaAndRegistrationArea();
                                }),
                        ),
                        if (statesAsync.hasError) ...[
                          const SizedBox(height: 8),
                          _RetryFetch(
                            message: 'Unable to fetch states.',
                            onRetry: () => ref.invalidate(statesProvider),
                          ),
                        ],
                        const SizedBox(height: 14),
                        AppDropdown(
                          label: lgasAsync.isLoading
                              ? 'Loading LGAs'
                              : 'LGA of residence',
                          items: lgaNames,
                          value: lga,
                          required: true,
                          onChanged:
                              stateId == null ||
                                  lgasAsync.isLoading ||
                                  lgasAsync.hasError ||
                                  lgaNames.isEmpty
                              ? null
                              : (value) => setState(() {
                                  lga = value;
                                  lgaId = _findOption(lgaOptions, value)?.id;
                                  _resetRegistrationArea();
                                }),
                        ),
                        if (stateId != null && lgasAsync.hasError) ...[
                          const SizedBox(height: 8),
                          _RetryFetch(
                            message: 'Unable to fetch LGAs.',
                            onRetry: () =>
                                ref.invalidate(lgasProvider(stateId)),
                          ),
                        ],
                        const SizedBox(height: 14),
                        AppDropdown(
                          label: registrationAreasAsync.isLoading
                              ? 'Loading registration areas'
                              : 'Registration area',
                          items: registrationAreaNames,
                          value: ra,
                          required: true,
                          onChanged:
                              lgaId == null ||
                                  registrationAreasAsync.isLoading ||
                                  registrationAreasAsync.hasError ||
                                  registrationAreaNames.isEmpty
                              ? null
                              : (value) => setState(() {
                                  ra = value;
                                  registrationAreaId = _findOption(
                                    registrationAreaOptions,
                                    value,
                                  )?.id;
                                }),
                        ),
                        if (lgaId != null &&
                            registrationAreasAsync.hasError) ...[
                          const SizedBox(height: 8),
                          _RetryFetch(
                            message: 'Unable to fetch registration areas.',
                            onRetry: () => ref.invalidate(
                              registrationAreasProvider(lgaId),
                            ),
                          ),
                        ],
                      ] else if (currentStep == 1) ...[
                        AppTextField(
                          label: 'Password',
                          controller: password,
                          required: true,
                          obscureText: true,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Confirm password',
                          controller: confirmPassword,
                          required: true,
                          obscureText: true,
                        ),
                      ] else ...[
                        AppTextField(
                          label: 'Full name',
                          controller: fullName,
                          required: true,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Email',
                          controller: email,
                          required: true,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          label: 'Phone',
                          controller: phone,
                          required: true,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 14),
                        AppDropdown(
                          label: 'Gender',
                          items: const ['female', 'male'],
                          value: gender,
                          required: true,
                          onChanged: (value) => setState(() => gender = value),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        if (currentStep > 0) ...[
                          Expanded(
                            child: AppButton(
                              label: 'Back',
                              icon: Icons.arrow_back_rounded,
                              secondary: true,
                              onPressed: loading ? null : _previousStep,
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          flex: currentStep == 0 ? 1 : 2,
                          child: AppButton(
                            label: currentStep == 2 ? 'Register' : 'Continue',
                            icon: currentStep == 2
                                ? Icons.person_add_alt_1_rounded
                                : Icons.arrow_forward_rounded,
                            loading: loading,
                            onPressed: !_canContinue || loading
                                ? null
                                : currentStep == 2
                                ? _submit
                                : _nextStep,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: loading ? null : () => context.go('/login'),
                      child: const Text('Already have an account? Login'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisterStepTracker extends StatelessWidget {
  const _RegisterStepTracker({required this.currentStep});

  final int currentStep;

  static const _steps = [
    ('Location', Icons.place_rounded),
    ('Security', Icons.lock_rounded),
    ('Profile', Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var index = 0; index < _steps.length; index++) ...[
            Expanded(
              child: _RegisterStepItem(
                label: _steps[index].$1,
                icon: _steps[index].$2,
                active: index == currentStep,
                complete: index < currentStep,
              ),
            ),
            if (index != _steps.length - 1)
              Container(
                width: 20,
                height: 2,
                color: index < currentStep
                    ? AppColors.primary
                    : AppColors.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _RegisterStepItem extends StatelessWidget {
  const _RegisterStepItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.complete,
  });

  final String label;
  final IconData icon;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final color = active || complete ? AppColors.primary : AppColors.muted;
    final background = active || complete
        ? AppColors.primary.withValues(alpha: .1)
        : AppColors.background;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(complete ? Icons.check_rounded : icon, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RetryFetch extends StatelessWidget {
  const _RetryFetch({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.danger, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
