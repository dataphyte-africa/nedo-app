import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/compact_floating_action_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../models/offline_submission.dart';
import '../models/result_submission.dart';
import '../providers/submission_provider.dart';
import '../widgets/result_list_components.dart';

class ElectionReportListScreen extends ConsumerStatefulWidget {
  const ElectionReportListScreen({super.key});

  @override
  ConsumerState<ElectionReportListScreen> createState() =>
      _ElectionReportListScreenState();
}

class _ElectionReportListScreenState
    extends ConsumerState<ElectionReportListScreen> {
  final searchController = TextEditingController();
  int selectedTab = 1;
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remoteAsync = ref.watch(resultSubmissionsProvider);
    final localSubmissions = ref
        .watch(submissionsProvider)
        .where((item) => item.type == SubmissionType.electionReport)
        .toList();
    final entries = [
      ...localSubmissions.map(_localEntry),
      ...(remoteAsync.valueOrNull ?? const <ResultSubmission>[]).map(
        _remoteEntry,
      ),
    ].where(_matchesFilter).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 34.h, 24.w, 0),
              child: Text(
                'Results',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 38.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
            ),
            SizedBox(height: 42.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: ResultsStatusTabs(
                selectedIndex: selectedTab,
                onChanged: (value) => setState(() => selectedTab = value),
              ),
            ),
            SizedBox(height: 28.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: ResultsSearchField(
                controller: searchController,
                onChanged: (value) => setState(() => query = value),
              ),
            ),
            SizedBox(height: 28.h),
            Expanded(
              child: _ResultsBody(
                remoteAsync: remoteAsync,
                entries: entries,
                onRefresh: () => ref.refresh(resultSubmissionsProvider.future),
                onRetry: () => ref.invalidate(resultSubmissionsProvider),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: CompactFloatingActionButton(
        label: 'Add result',
        icon: Icons.add_box_outlined,
        onPressed: () => context.push('/election-report/new'),
      ),
    );
  }

  _ResultEntry _remoteEntry(ResultSubmission item) {
    return _ResultEntry(
      locationName: item.locationName.isEmpty
          ? 'Location not available'
          : item.locationName,
      locationLevel: item.locationLevel,
      electionCycle: item.electionCycle.isEmpty
          ? 'Election cycle unavailable'
          : item.electionCycle,
      occurredAt: item.createdAt,
      status: ResultListStatus.submitted,
      onTap: () => context.push('/election-report/${item.id}', extra: item),
    );
  }

  _ResultEntry _localEntry(OfflineSubmission item) {
    final payload = item.payload;
    final source = payload['result_source']?.toString() ?? '';
    return _ResultEntry(
      locationName:
          payload['_location_name']?.toString() ?? 'Location not available',
      locationLevel: source == 'registration_area'
          ? 'Registration Area'
          : 'Polling Unit',
      electionCycle:
          payload['_election_cycle_name']?.toString() ??
          payload['_election_name']?.toString() ??
          'Election cycle unavailable',
      occurredAt: item.createdAt,
      status: item.status == SubmissionStatus.submitted
          ? ResultListStatus.submitted
          : ResultListStatus.offline,
      onTap: () =>
          context.push('/election-report/offline/${item.id}', extra: item),
    );
  }

  bool _matchesFilter(_ResultEntry entry) {
    final matchesTab = switch (selectedTab) {
      1 => entry.status == ResultListStatus.offline,
      2 => entry.status == ResultListStatus.submitted,
      _ => true,
    };
    final normalizedQuery = query.trim().toLowerCase();
    return matchesTab &&
        (normalizedQuery.isEmpty ||
            entry.locationName.toLowerCase().contains(normalizedQuery));
  }
}

class _ResultEntry {
  const _ResultEntry({
    required this.locationName,
    required this.locationLevel,
    required this.electionCycle,
    required this.occurredAt,
    required this.status,
    required this.onTap,
  });

  final String locationName;
  final String locationLevel;
  final String electionCycle;
  final DateTime? occurredAt;
  final ResultListStatus status;
  final VoidCallback onTap;
}

class _ResultsBody extends StatelessWidget {
  const _ResultsBody({
    required this.remoteAsync,
    required this.entries,
    required this.onRefresh,
    required this.onRetry,
  });

  final AsyncValue<List<ResultSubmission>> remoteAsync;
  final List<_ResultEntry> entries;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (remoteAsync.isLoading && entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (remoteAsync.hasError && entries.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24.w, 10.h, 24.w, 120.h),
        children: [
          _ResultsError(
            message: errorMessage(remoteAsync.error!),
            onRetry: onRetry,
          ),
        ],
      );
    }
    if (entries.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24.w, 70.h, 24.w, 120.h),
          children: const [
            EmptyState(
              icon: Icons.how_to_vote_rounded,
              title: 'No results found',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 120.h),
        itemCount: entries.length,
        separatorBuilder: (_, __) => SizedBox(height: 20.h),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return ElectionResultListCard(
            locationName: entry.locationName,
            locationLevel: entry.locationLevel,
            electionCycle: entry.electionCycle,
            occurredAt: entry.occurredAt,
            status: entry.status,
            onTap: entry.onTap,
          );
        },
      ),
    );
  }
}

class _ResultsError extends StatelessWidget {
  const _ResultsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.muted, size: 42),
          SizedBox(height: 12.h),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 14.h),
          AppButton(label: 'Retry', onPressed: onRetry),
        ],
      ),
    );
  }
}
