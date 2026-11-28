import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/services/sync_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/models/app_election.dart';
import '../../election_report/providers/election_provider.dart';
import '../../election_report/providers/submission_provider.dart';
import '../../incident/providers/incident_submission_provider.dart';
import '../../election_update/models/election_update_question.dart';
import '../models/dashboard_data.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/home_header.dart';
import '../widgets/home_observation_card.dart';
import '../widgets/home_report_option_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.invalidate(electionsProvider);
      ref.invalidate(dashboardProvider);
      ref.read(syncServiceProvider).syncPending();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final submissions = ref.watch(submissionsProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final electionCycles =
        ref.watch(electionsProvider).valueOrNull ?? const <AppElection>[];
    final openCycle = electionCycles.where((cycle) => cycle.isOpen).firstOrNull;
    final dashboard = dashboardAsync.valueOrNull;
    final localResultCount = submissions
        .where((item) => item.type == SubmissionType.electionReport)
        .length;
    final localReportCount = submissions
        .where((item) => item.type == SubmissionType.incident)
        .length;
    final displayedStats = DashboardStats(
      totalSubmissions:
          (dashboard?.stats.totalSubmissions ?? 0) + submissions.length,
      electionDataCount:
          (dashboard?.stats.electionDataCount ?? 0) + localResultCount,
      incidentReportCount:
          (dashboard?.stats.incidentReportCount ?? 0) + localReportCount,
    );
    final contributor = dashboard?.contributor;
    final observationArea = dashboard?.observationArea;
    final name = contributor?.name.isNotEmpty == true
        ? contributor!.name
        : user?.fullName.isNotEmpty == true
        ? user!.fullName
        : 'Contributor';
    final pollingUnit = observationArea?.name.isNotEmpty == true
        ? observationArea!.name
        : contributor?.pollingUnit.isNotEmpty == true
        ? contributor!.pollingUnit
        : user?.pollingUnit.isNotEmpty == true
        ? user!.pollingUnit
        : contributor?.registrationArea.isNotEmpty == true
        ? contributor!.registrationArea
        : user?.registrationArea ?? '-';
    final lga = observationArea?.lga.isNotEmpty == true
        ? observationArea!.lga
        : contributor?.lga.isNotEmpty == true
        ? contributor!.lga
        : user?.lga ?? '-';
    final state = observationArea?.state.isNotEmpty == true
        ? observationArea!.state
        : contributor?.state.isNotEmpty == true
        ? contributor!.state
        : user?.state ?? '-';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HomeHeader(
                name: _titleCase(name),
                imageUrl: contributor?.profileImageUrl ?? user?.profileImageUrl,
              ),
              SizedBox(height: 26.h),
              HomeObservationCard(
                pollingUnit: pollingUnit,
                lga: lga,
                state: state,
                stats: displayedStats,
                loading: dashboardAsync.isLoading && submissions.isEmpty,
              ),
              SizedBox(height: 28.h),
              Text(
                'What would you like to report?',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  letterSpacing: -.4,
                ),
              ),
              SizedBox(height: 16.h),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await Future.wait([
                      ref.refresh(dashboardProvider.future),
                      ref.refresh(electionsProvider.future),
                    ]);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(bottom: 30.h),
                    children: [
                      if (dashboardAsync.hasError) ...[
                        _DashboardError(
                          onRetry: () => ref.invalidate(dashboardProvider),
                        ),
                        SizedBox(height: 16.h),
                      ],
                      for (final option in _reportOptions(
                        context,
                        openCycle: openCycle,
                      )) ...[
                        HomeReportOptionCard(option: option),
                        SizedBox(height: 18.h),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<HomeReportOption> _reportOptions(
    BuildContext context, {
    AppElection? openCycle,
  }) => [
    HomeReportOption(
      title: 'Pre-Election Update',
      subtitle: 'Report polling-unit readiness.',
      iconAsset: 'assets/images/home/report_icons/pre_election_update.png',
      countdownTarget: openCycle?.electionDate,
      onTap: () => _openElectionUpdateFlow(context, preElectionUpdateType),
    ),
    HomeReportOption(
      title: 'Election Process Updates',
      subtitle: 'Record accreditation, voting, & counting.',
      iconAsset: 'assets/images/home/report_icons/election_process.png',
      onTap: () => _openElectionUpdateFlow(context, electionProcessUpdateType),
    ),
    HomeReportOption(
      title: 'Incident Reports',
      subtitle: 'Report anything unusual during voting.',
      iconAsset: 'assets/images/home/report_icons/incident_report.png',
      onTap: () => _openIncidentForm(context, electionIncidentFormType),
    ),
    HomeReportOption(
      title: 'Election Results',
      subtitle: 'Submit polling-unit results.',
      iconAsset: 'assets/images/home/report_icons/election_result.png',
      onTap: () => context.push('/election-report/new'),
    ),
    HomeReportOption(
      title: 'Post-Election Update',
      subtitle: 'Report activities after voting concludes.',
      iconAsset: 'assets/images/home/report_icons/post_election.png',
      onTap: () => _openElectionUpdateFlow(context, postElectionUpdateType),
    ),
  ];

  void _openIncidentForm(BuildContext context, String formType) {
    context.push(
      Uri(
        path: '/incident/new',
        queryParameters: {'type': formType},
      ).toString(),
    );
  }

  void _openElectionUpdateFlow(BuildContext context, String flowType) {
    context.push(
      Uri(
        path: '/election-update/new',
        queryParameters: {'type': flowType},
      ).toString(),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.warning.withValues(alpha: .18)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.warning, size: 18.sp),
          SizedBox(width: 8.w),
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
