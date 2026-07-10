import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/storage/shared_prefs_service.dart';
import '../../../core/widgets/app_button.dart';

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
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

  @override
  Widget build(BuildContext context) {
    final user = SharedPrefsService.user;
    final name = user?.fullName.trim().isNotEmpty == true
        ? user!.fullName.trim()
        : 'Contributor';
    final emailOrPhone = user?.email.trim().isNotEmpty == true
        ? user!.email.trim()
        : user?.phone.trim() ?? '';
    final initials = _initialsFrom(name);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => context.go('/login'),
                        child: const Text('Login another account'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: .2),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 92,
                            width: 92,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .72),
                                width: 4,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            name,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          if (emailOrPhone.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              emailOrPhone,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .82),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 38),
                    Icon(
                      biometricAvailable
                          ? Icons.fingerprint_rounded
                          : Icons.lock_outline_rounded,
                      color: AppColors.primary,
                      size: 68,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      biometricAvailable
                          ? 'Confirm it is you'
                          : 'Unlock your account',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: AppColors.text,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      checkingBiometric
                          ? 'Checking your phone security...'
                          : biometricAvailable
                          ? 'Use your fingerprint, face unlock, or device passcode to continue.'
                          : 'This phone does not have biometric unlock available. Continue with your password.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.muted,
                        height: 1.42,
                      ),
                    ),
                    const SizedBox(height: 28),
                    AppButton(
                      label: biometricAvailable
                          ? 'Unlock with biometrics'
                          : 'Use password',
                      icon: biometricAvailable
                          ? Icons.fingerprint_rounded
                          : Icons.lock_open_rounded,
                      loading: loading || checkingBiometric,
                      onPressed: checkingBiometric
                          ? null
                          : biometricAvailable
                          ? _unlock
                          : () => context.go('/login'),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Login another account',
                      icon: Icons.person_add_alt_1_rounded,
                      secondary: true,
                      onPressed: () => context.go('/login'),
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

  String _initialsFrom(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'EC';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }
}
