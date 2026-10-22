import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/services/local_data_sync_service.dart';
import '../../../core/widgets/account_deletion_confirmation_dialog.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/local_data_status_card.dart';
import '../../../core/widgets/logout_confirmation_dialog.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/providers/auth_provider.dart';
import '../../election_report/providers/submission_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late Future<void> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = Future.value();
  }

  Future<void> _refreshProfile() async {
    await ref.read(localDataSyncServiceProvider).syncNow();
  }

  void _retryProfile() {
    setState(() {
      _profileFuture = _refreshProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final submissions = ref.watch(submissionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  height: 70,
                  width: 70,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AppColors.primary,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.fullName.isEmpty ?? true
                      ? 'Contributor'
                      : user!.fullName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: const TextStyle(color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeader(
                  'Assigned area',
                  action: FutureBuilder<void>(
                    future: _profileFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }
                      return IconButton(
                        tooltip: 'Refresh local data',
                        onPressed: _retryProfile,
                        icon: const Icon(Icons.refresh_rounded),
                      );
                    },
                  ),
                ),
                FutureBuilder<void>(
                  future: _profileFuture,
                  builder: (context, snapshot) {
                    if (!snapshot.hasError) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _ProfileError(onRetry: _retryProfile),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _Info(label: 'State', value: user?.state ?? '-'),
                _Info(label: 'LGA', value: user?.lga ?? '-'),
                _Info(
                  label: 'Registration area',
                  value: user?.registrationArea ?? '-',
                ),
                _Info(
                  label: 'Cached submissions',
                  value: submissions.length.toString(),
                ),
                const SizedBox(height: 6),
                AppButton(
                  label: 'Update profile',
                  icon: Icons.manage_accounts_rounded,
                  secondary: true,
                  onPressed: () => context.push('/profile/edit'),
                ),
                const SizedBox(height: 10),
                AppButton(
                  label: 'Change password',
                  icon: Icons.lock_reset_rounded,
                  secondary: true,
                  onPressed: () => context.push('/profile/password'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          LocalDataStatusCard(lgaId: int.tryParse(user?.lgaId ?? '')),
          const SizedBox(height: 20),
          AppButton(
            label: 'Logout',
            icon: Icons.logout_rounded,
            secondary: true,
            onPressed: () async {
              if (!await confirmLogout(context) || !context.mounted) return;
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Delete account',
            icon: Icons.delete_forever_rounded,
            secondary: true,
            destructive: true,
            onPressed: () async {
              if (!await confirmAccountDeletion(context) || !context.mounted) {
                return;
              }
              await ref.read(authControllerProvider.notifier).deleteAccount();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AppColors.muted)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.onRetry});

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
          const Expanded(
            child: Text(
              'Unable to refresh some local data.',
              style: TextStyle(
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
