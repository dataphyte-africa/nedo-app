import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/services/sync_service.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/submission_status_badge.dart';
import '../../auth/providers/auth_provider.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/submission_provider.dart';
import '../models/dashboard_data.dart';
import '../providers/dashboard_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(syncServiceProvider).syncPending());
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final submissions = ref.watch(submissionsProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final dashboard = dashboardAsync.valueOrNull;
    final contributor = dashboard?.contributor;
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDark, AppColors.primary],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: .22),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.verified_user_rounded,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(height: 18),
                Text(
                  'Welcome, ${_titleCase(contributor?.name.isNotEmpty == true ? contributor!.name : (user?.fullName.isEmpty ?? true ? 'Contributor' : user!.fullName))}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '${contributor?.registrationArea.isNotEmpty == true ? contributor!.registrationArea : user?.registrationArea ?? '-'} • ${contributor?.lga.isNotEmpty == true ? contributor!.lga : user?.lga ?? '-'} • ${contributor?.state.isNotEmpty == true ? contributor!.state : user?.state ?? '-'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .84),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _DashboardStatsRow(
            stats: dashboard?.stats,
            loading: dashboardAsync.isLoading,
          ),
          if (dashboardAsync.hasError) ...[
            const SizedBox(height: 10),
            _DashboardError(onRetry: () => ref.invalidate(dashboardProvider)),
          ],
          const SizedBox(height: 24),
          const SectionHeader('Quick actions'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  title: 'Result',
                  icon: Icons.how_to_vote_rounded,
                  onTap: () => context.go('/election-report'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickAction(
                  title: 'Incident Report',
                  icon: Icons.report_rounded,
                  onTap: () => context.go('/incident'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const SectionHeader('Recent submissions'),
          const SizedBox(height: 12),
          if (submissions.isEmpty &&
              (dashboard?.recentSubmissions.isEmpty ?? true))
            const AppCard(
              padding: EdgeInsets.symmetric(vertical: 22, horizontal: 16),
              child: EmptyState(
                icon: Icons.inbox_rounded,
                title: 'No submissions yet',
              ),
            )
          else ...[
            ...submissions
                .take(6)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.primary.withValues(
                              alpha: .1,
                            ),
                            child: Icon(
                              item.type == SubmissionType.electionReport
                                  ? Icons.how_to_vote_rounded
                                  : Icons.report_rounded,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.type ==
                                                SubmissionType.electionReport
                                            ? 'Result'
                                            : 'Incident Report',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    SubmissionStatusBadge(item.status),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _submissionTitle(item),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w600,
                                    height: 1.25,
                                  ),
                                ),
                                Text(
                                  _formatDate(item.createdAt),
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ...?dashboard?.recentSubmissions
                .take(6 - submissions.take(6).length)
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _DashboardSubmissionCard(item),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}

class _DashboardStatsRow extends StatelessWidget {
  const _DashboardStatsRow({required this.stats, required this.loading});

  final DashboardStats? stats;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Total',
            value: loading ? '-' : formatCount(stats?.totalSubmissions ?? 0),
            icon: Icons.inbox_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Results',
            value: loading ? '-' : formatCount(stats?.electionDataCount ?? 0),
            icon: Icons.how_to_vote_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            label: 'Incidents',
            value: loading ? '-' : formatCount(stats?.incidentReportCount ?? 0),
            icon: Icons.report_rounded,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: AppColors.warning,
            size: 18,
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Unable to refresh dashboard.',
              style: TextStyle(
                color: Color(0xFF92400E),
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

class _DashboardSubmissionCard extends StatelessWidget {
  const _DashboardSubmissionCard(this.item);

  final DashboardSubmission item;

  @override
  Widget build(BuildContext context) {
    final isResult = item.formType == 'election_data';
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: .1),
            child: Icon(
              isResult ? Icons.how_to_vote_rounded : Icons.report_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isResult ? 'Result' : 'Incident Report',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const Text(
                      'Submitted',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  _titleCase(
                    item.electionName.isEmpty
                        ? item.category
                        : item.electionName,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                Text(
                  item.createdAt == null ? '-' : _formatDate(item.createdAt!),
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _submissionTitle(OfflineSubmission item) {
  final election =
      item.payload['election']?.toString() ??
      item.payload['election_name']?.toString() ??
      item.payload['_election_name']?.toString();
  if (election == null || election.trim().isEmpty) {
    return 'Draft Submission';
  }
  return _titleCase(election);
}

String _formatDate(DateTime value) {
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '${value.day}/${value.month}/${value.year} $hour:$minute $period';
}

String _titleCase(String value) {
  return value
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .map((word) {
        if (word.length == 1) return word.toUpperCase();
        return '${word[0].toUpperCase()}${word.substring(1)}';
      })
      .join(' ');
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.title,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, height: 1.2),
          ),
        ],
      ),
    );
  }
}
