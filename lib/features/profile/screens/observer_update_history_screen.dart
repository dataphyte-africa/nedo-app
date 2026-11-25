import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../election_update/screens/election_update_detail_screen.dart';
import '../../incident/models/incident_submission.dart';
import '../providers/coordinator_observer_provider.dart';
import '../widgets/profile_page_header.dart';

class ObserverUpdateHistoryScreen extends ConsumerStatefulWidget {
  const ObserverUpdateHistoryScreen({
    super.key,
    required this.title,
    required this.completedAt,
    required this.phase,
    required this.observerId,
    required this.submissions,
  });

  final String title;
  final String completedAt;
  final String phase;
  final int observerId;
  final List<IncidentSubmission> submissions;

  @override
  ConsumerState<ObserverUpdateHistoryScreen> createState() =>
      _ObserverUpdateHistoryScreenState();
}

class _ObserverUpdateHistoryScreenState
    extends ConsumerState<ObserverUpdateHistoryScreen> {
  final searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final historyQuery = CoordinatorObserverHistoryQuery(
      observerId: widget.observerId,
      type: widget.phase,
      search: query,
    );
    final historyAsync = ref.watch(
      coordinatorObserverUpdatesProvider(historyQuery),
    );
    final locations = historyAsync.valueOrNull?.items ?? widget.submissions;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 0),
              child: Column(
                children: [
                  ProfilePageHeader(
                    title: widget.title,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                  Text(
                    widget.completedAt,
                    style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 28.h),
                children: [
                  _LocationSearchField(
                    controller: searchController,
                    onChanged: (value) => setState(() => query = value),
                  ),
                  SizedBox(height: 22.h),
                  if (historyAsync.isLoading && !historyAsync.hasValue)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (historyAsync.hasError && !historyAsync.hasValue)
                    _UpdateHistoryError(
                      message: errorMessage(historyAsync.error!),
                      onRetry: () => ref.invalidate(
                        coordinatorObserverUpdatesProvider(historyQuery),
                      ),
                    )
                  else if (locations.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 48.h),
                      child: Text(
                        'No locations found',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 15.sp,
                        ),
                      ),
                    )
                  else
                    ...locations.map(
                      (submission) => Padding(
                        padding: EdgeInsets.only(bottom: 12.h),
                        child: _LocationUpdateCard(
                          submission: submission,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ElectionUpdateDetailScreen(
                                submission: submission,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationSearchField extends StatelessWidget {
  const _LocationSearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: TextStyle(color: AppColors.text, fontSize: 16.sp),
      decoration: InputDecoration(
        hintText: 'Search locations',
        hintStyle: TextStyle(color: AppColors.muted, fontSize: 15.sp),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: AppColors.muted,
          size: 23.sp,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(vertical: 15.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14.r),
          borderSide: const BorderSide(color: Color(0xFFDDE3E9)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14.r),
          borderSide: const BorderSide(color: Color(0xFFDDE3E9)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14.r),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      ),
    );
  }
}

class _LocationUpdateCard extends StatelessWidget {
  const _LocationUpdateCard({required this.submission, required this.onTap});

  final IncidentSubmission submission;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final location = submission.locationName.isEmpty
        ? 'Location unavailable'
        : submission.locationName;
    final answered = submission.totalQuestions > 0
        ? '${submission.answeredCount}/${submission.totalQuestions} answered'
        : '${submission.answeredCount} answered';
    final cycle = submission.electionCycle.isEmpty
        ? 'Election cycle unavailable'
        : submission.electionCycle;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17.r),
        child: Container(
          padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 12.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17.r),
            border: Border.all(color: const Color(0xFFE5E9ED)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                location,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 7.h),
              Row(
                children: [
                  Text(
                    submission.locationLevel,
                    style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                  ),
                  Container(
                    width: 6.r,
                    height: 6.r,
                    margin: EdgeInsets.symmetric(horizontal: 9.w),
                    decoration: const BoxDecoration(
                      color: Color(0xFFDDE1E6),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    answered,
                    style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 9.h),
                child: const Divider(height: 1, color: Color(0xFFE8EAED)),
              ),
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    color: AppColors.muted,
                    size: 18.sp,
                  ),
                  SizedBox(width: 9.w),
                  Expanded(
                    child: Text(
                      cycle,
                      style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5F7EC),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Text(
                      'Submitted',
                      style: TextStyle(
                        color: const Color(0xFF16A34A),
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateHistoryError extends StatelessWidget {
  const _UpdateHistoryError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 28.h),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
          ),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}
