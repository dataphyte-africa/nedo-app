import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_toast.dart';
import '../../auth/providers/auth_provider.dart';
import '../../election_report/models/result_submission.dart';
import '../../election_report/screens/election_report_detail_screen.dart';
import '../../incident/models/incident_submission.dart';
import '../../incident/screens/incident_detail_screen.dart';
import '../models/coordinator_observer.dart';
import '../models/coordinator_observer_history.dart';
import '../providers/coordinator_observer_provider.dart';
import 'observer_update_history_screen.dart';
import '../widgets/profile_components.dart';
import '../widgets/profile_page_header.dart';

class ObserverDetailsScreen extends ConsumerStatefulWidget {
  const ObserverDetailsScreen({
    super.key,
    this.observerIndex = 0,
    this.observer,
  });

  final int observerIndex;
  final CoordinatorObserver? observer;

  @override
  ConsumerState<ObserverDetailsScreen> createState() =>
      _ObserverDetailsScreenState();
}

class _ObserverDetailsScreenState extends ConsumerState<ObserverDetailsScreen> {
  int selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final observerId = widget.observer?.id ?? widget.observerIndex;
    final observerDetailsAsync = ref.watch(
      coordinatorObserverDetailsProvider(observerId),
    );
    final details = observerDetailsAsync.valueOrNull ?? widget.observer;
    final stateName = details?.state.trim().isNotEmpty == true
        ? details!.state
        : user?.state.trim().isNotEmpty == true
        ? user!.state
        : 'Kwara';
    final observerName = details?.name.trim().isNotEmpty == true
        ? details!.name
        : user?.fullName.trim().isNotEmpty == true
        ? user!.fullName
        : 'Muhammad Jamiu';
    final registrationArea = details?.registrationArea.trim().isNotEmpty == true
        ? details!.registrationArea
        : user?.registrationArea.trim().isNotEmpty == true
        ? user!.registrationArea
        : _observerAreas[widget.observerIndex % _observerAreas.length];
    final email = details?.email.trim().isNotEmpty == true
        ? details!.email
        : user?.email.trim().isNotEmpty == true
        ? user!.email
        : 'adaeze@gmail.com';
    final phone = details?.phone.trim().isNotEmpty == true
        ? details!.phone
        : widget.observer?.phone ?? '';
    final lga = details?.lga.trim().isNotEmpty == true
        ? details!.lga
        : user?.lga.trim().isNotEmpty == true
        ? user!.lga
        : 'Ilorin west';
    final lastActive = details?.lastActiveAt == null
        ? 'Not available'
        : formatGmtPlusOne(details!.lastActiveAt!);
    final tabContent = switch (selectedTab) {
      0 => ListView(
        padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 28.h),
        children: [
          _ObserverStatsGrid(stats: details?.stats),
          SizedBox(height: 20.h),
          _ObserverInformationCard(
            lastActive: lastActive,
            registrationArea: registrationArea,
            email: email,
            phone: phone,
            state: stateName,
            lga: lga,
            onCall: () => _callObserver(context, phone),
          ),
        ],
      ),
      1 => Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: _ObserverUpdatesList(observerId: observerId),
      ),
      2 => _ObserverIncidentsList(observerId: observerId),
      3 => _ObserverResultsList(observerId: observerId),
      _ => ListView(
        padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 28.h),
        children: [_ObserverTabPlaceholder(label: _tabLabels[selectedTab])],
      ),
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 0),
              child: ProfilePageHeader(
                title: user?.isStateCoordinator == true
                    ? 'Coordinator details'
                    : 'Observer details',
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 0),
              child: ProfileHeroCard(
                name: observerName,
                imageUrl:
                    details?.profileImageUrl ??
                    widget.observer?.profileImageUrl ??
                    user?.profileImageUrl,
                subtitle: 'Election Observer',
              ),
            ),
            SizedBox(height: 20.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: _ObserverTabs(
                selectedIndex: selectedTab,
                onChanged: (index) => setState(() => selectedTab = index),
              ),
            ),
            SizedBox(height: 26.h),
            Expanded(child: tabContent),
          ],
        ),
      ),
    );
  }

  Future<void> _callObserver(BuildContext context, String phone) async {
    final normalizedPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (normalizedPhone.isEmpty) {
      AppToast.error(context, 'This observer has no phone number.');
      return;
    }

    final launched = await launchUrl(
      Uri(scheme: 'tel', path: normalizedPhone),
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      AppToast.error(context, 'Unable to open the phone app.');
    }
  }
}

class _ObserverTabs extends StatelessWidget {
  const _ObserverTabs({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48.h,
      padding: EdgeInsets.all(5.r),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F4),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          for (var index = 0; index < _tabLabels.length; index++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(index),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selectedIndex == index
                        ? Colors.white
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(13.r),
                  ),
                  child: Text(
                    _tabLabels[index],
                    style: TextStyle(
                      color: selectedIndex == index
                          ? AppColors.text
                          : AppColors.muted,
                      fontSize: 14.sp,
                      fontWeight: selectedIndex == index
                          ? FontWeight.w500
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ObserverStatsGrid extends StatelessWidget {
  const _ObserverStatsGrid({required this.stats});

  final CoordinatorObserverStats? stats;

  @override
  Widget build(BuildContext context) {
    final statItems = [
      ('Submissions', stats?.totalSubmissions.toString() ?? '—'),
      (
        'Election updates',
        stats == null
            ? '—'
            : '${stats!.electionUpdatePhasesWithSubmissions}/${stats!.electionUpdateTotalPhases}',
      ),
      ('Results', stats?.results.toString() ?? '—'),
      ('Incidents', stats?.incidents.toString() ?? '—'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14.w,
        mainAxisSpacing: 14.h,
        mainAxisExtent: 87.h,
      ),
      itemCount: statItems.length,
      itemBuilder: (context, index) {
        return Container(
          padding: EdgeInsets.fromLTRB(15.w, 14.h, 12.w, 10.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(23.r),
            border: Border.all(color: const Color(0xFFDDE3E9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                statItems[index].$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
              ),
              SizedBox(height: 7.h),
              Text(
                statItems[index].$2,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 25.sp,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ObserverUpdatesList extends ConsumerWidget {
  const _ObserverUpdatesList({required this.observerId});

  final int observerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phases = [
      (
        type: 'pre',
        title: 'Pre-Election Update',
        icon: Icons.calendar_month_rounded,
        iconColor: const Color(0xFF3B82F6),
        iconBackground: const Color(0xFFEFF5FF),
      ),
      (
        type: 'during',
        title: 'Election Process Updates',
        icon: Icons.assignment_rounded,
        iconColor: const Color(0xFFF97316),
        iconBackground: const Color(0xFFFFF4E8),
      ),
      (
        type: 'post',
        title: 'Post-Election Update',
        icon: Icons.archive_rounded,
        iconColor: const Color(0xFF16A34A),
        iconBackground: const Color(0xFFEAF9F0),
      ),
    ];

    return ListView(
      padding: EdgeInsets.only(bottom: 28.h),
      children: [
        for (final phase in phases) ...[
          _ObserverUpdatePhaseCard(
            observerId: observerId,
            phase: phase.type,
            title: phase.title,
            icon: phase.icon,
            iconColor: phase.iconColor,
            iconBackground: phase.iconBackground,
            page: ref.watch(
              coordinatorObserverUpdatesProvider(
                CoordinatorObserverHistoryQuery(
                  observerId: observerId,
                  type: phase.type,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
        ],
      ],
    );
  }
}

class _ObserverUpdatePhaseCard extends StatelessWidget {
  const _ObserverUpdatePhaseCard({
    required this.observerId,
    required this.phase,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.page,
  });

  final int observerId;
  final String phase;
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final AsyncValue<CoordinatorObserverHistoryPage<IncidentSubmission>> page;

  @override
  Widget build(BuildContext context) {
    final submissions = page.valueOrNull?.items ?? const <IncidentSubmission>[];
    final latest = submissions.isEmpty
        ? null
        : (submissions.first.submittedAt ?? submissions.first.createdAt);
    final completedAt = latest == null
        ? 'Not submitted'
        : 'Completed ${formatGmtPlusOne(latest)}';
    final update = _ObserverUpdate(
      title: title,
      completedAt: completedAt,
      phase: phase,
      icon: icon,
      iconColor: iconColor,
      iconBackground: iconBackground,
      complete: submissions.isNotEmpty,
    );
    return _ObserverUpdateCard(
      update: update,
      onTap: submissions.isEmpty
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ObserverUpdateHistoryScreen(
                  title: title,
                  completedAt: completedAt,
                  phase: phase,
                  observerId: observerId,
                  submissions: submissions,
                ),
              ),
            ),
    );
  }
}

class _ObserverUpdateCard extends StatelessWidget {
  const _ObserverUpdateCard({required this.update, required this.onTap});

  final _ObserverUpdate update;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = update.complete
        ? const Color(0xFF16A34A)
        : const Color(0xFFD4D8DE);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24.r),
        child: Container(
          height: 80.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: const Color(0xFFDDE3E9)),
          ),
          child: Row(
            children: [
              Container(
                width: 44.r,
                height: 44.r,
                decoration: BoxDecoration(
                  color: update.iconBackground,
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(update.icon, color: update.iconColor, size: 22.sp),
              ),
              SizedBox(width: 13.w),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      update.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      update.completedAt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 10.w),
              Container(
                width: 20.r,
                height: 20.r,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 14.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ObserverUpdate {
  const _ObserverUpdate({
    required this.title,
    required this.completedAt,
    required this.phase,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.complete,
  });

  final String title;
  final String completedAt;
  final String phase;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final bool complete;
}

class _ObserverIncidentsList extends ConsumerStatefulWidget {
  const _ObserverIncidentsList({required this.observerId});

  final int observerId;

  @override
  ConsumerState<_ObserverIncidentsList> createState() =>
      _ObserverIncidentsListState();
}

class _ObserverIncidentsListState
    extends ConsumerState<_ObserverIncidentsList> {
  final searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pageAsync = ref.watch(
      coordinatorObserverIncidentsProvider(
        CoordinatorObserverHistoryQuery(
          observerId: widget.observerId,
          search: query,
        ),
      ),
    );
    final incidents =
        pageAsync.valueOrNull?.items ?? const <IncidentSubmission>[];

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: _IncidentSearchField(
            controller: searchController,
            onChanged: (value) => setState(() => query = value),
          ),
        ),
        SizedBox(height: 14.h),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 28.h),
            children: [
              if (pageAsync.isLoading && !pageAsync.hasValue)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (pageAsync.hasError && !pageAsync.hasValue)
                _ObserverHistoryError(
                  message: errorMessage(pageAsync.error!),
                  onRetry: () => ref.invalidate(
                    coordinatorObserverIncidentsProvider(
                      CoordinatorObserverHistoryQuery(
                        observerId: widget.observerId,
                        search: query,
                      ),
                    ),
                  ),
                )
              else if (incidents.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.h),
                  child: Text(
                    'No incidents found',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
                  ),
                )
              else
                ...incidents.map(
                  (incident) => Padding(
                    padding: EdgeInsets.only(bottom: 12.h),
                    child: _ObserverIncidentCard(
                      submission: incident,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              IncidentDetailScreen(submission: incident),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IncidentSearchField extends StatelessWidget {
  const _IncidentSearchField({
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
        hintText: 'Search Incidents',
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

class _ObserverIncidentCard extends StatelessWidget {
  const _ObserverIncidentCard({required this.submission, required this.onTap});

  final IncidentSubmission submission;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final incidentType = submission.incidentTypeLabel.isNotEmpty
        ? submission.incidentTypeLabel
        : submission.category;
    final occurredAt = submission.createdAt == null
        ? formatTimeString(submission.incidenceTime)
        : formatGmtPlusOne(submission.createdAt!);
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
                incidentType,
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
                    occurredAt,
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
                      submission.electionCycle.isEmpty
                          ? 'Election cycle unavailable'
                          : submission.electionCycle,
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

class _ObserverHistoryError extends StatelessWidget {
  const _ObserverHistoryError({required this.message, required this.onRetry});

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

class _ObserverResultsList extends ConsumerStatefulWidget {
  const _ObserverResultsList({required this.observerId});

  final int observerId;

  @override
  ConsumerState<_ObserverResultsList> createState() =>
      _ObserverResultsListState();
}

class _ObserverResultsListState extends ConsumerState<_ObserverResultsList> {
  final searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pageAsync = ref.watch(
      coordinatorObserverResultsProvider(
        CoordinatorObserverHistoryQuery(
          observerId: widget.observerId,
          search: query,
        ),
      ),
    );
    final results = pageAsync.valueOrNull?.items ?? const <ResultSubmission>[];

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: _ResultSearchField(
            controller: searchController,
            onChanged: (value) => setState(() => query = value),
          ),
        ),
        SizedBox(height: 14.h),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 28.h),
            children: [
              if (pageAsync.isLoading && !pageAsync.hasValue)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (pageAsync.hasError && !pageAsync.hasValue)
                _ObserverHistoryError(
                  message: errorMessage(pageAsync.error!),
                  onRetry: () => ref.invalidate(
                    coordinatorObserverResultsProvider(
                      CoordinatorObserverHistoryQuery(
                        observerId: widget.observerId,
                        search: query,
                      ),
                    ),
                  ),
                )
              else if (results.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.h),
                  child: Text(
                    'No results found',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
                  ),
                )
              else
                ...results.map(
                  (result) => Padding(
                    padding: EdgeInsets.only(bottom: 12.h),
                    child: _ObserverResultCard(
                      submission: result,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ElectionReportDetailScreen(submission: result),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultSearchField extends StatelessWidget {
  const _ResultSearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: TextStyle(color: AppColors.text, fontSize: 16.sp),
      decoration: InputDecoration(
        hintText: 'Search Location',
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

class _ObserverResultCard extends StatelessWidget {
  const _ObserverResultCard({required this.submission, required this.onTap});

  final ResultSubmission submission;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final location = submission.locationName.isEmpty
        ? 'Location unavailable'
        : submission.locationName;
    final occurredAt = submission.createdAt == null
        ? 'Date unavailable'
        : formatGmtPlusOne(submission.createdAt!);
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
                    occurredAt,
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
                      submission.electionCycle.isEmpty
                          ? 'Election cycle unavailable'
                          : submission.electionCycle,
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

class _ObserverInformationCard extends StatelessWidget {
  const _ObserverInformationCard({
    required this.lastActive,
    required this.registrationArea,
    required this.email,
    required this.phone,
    required this.state,
    required this.lga,
    required this.onCall,
  });

  final String lastActive;
  final String registrationArea;
  final String email;
  final String phone;
  final String state;
  final String lga;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE9EDF1)),
      ),
      child: Column(
        children: [
          _ObserverDetailRow(label: 'Last active', value: lastActive),
          _ObserverDetailRow(
            label: 'Registration Area',
            value: registrationArea,
          ),
          _ObserverDetailRow(label: 'Email', value: email),
          _ObserverDetailRow(label: 'Phone number', value: phone),
          _ObserverDetailRow(label: 'State', value: state),
          _ObserverDetailRow(label: 'LGA', value: lga),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            height: 48.h,
            child: OutlinedButton.icon(
              onPressed: onCall,
              icon: Icon(Icons.phone_outlined, size: 19.sp),
              label: Text(
                'Call observer',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w500),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: Color(0xFFDDE3E9)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ObserverDetailRow extends StatelessWidget {
  const _ObserverDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 9.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
            ),
          ),
          SizedBox(width: 12.w),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 15.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ObserverTabPlaceholder extends StatelessWidget {
  const _ObserverTabPlaceholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 70.h),
      child: Text(
        '$label will be available soon.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
      ),
    );
  }
}

const _tabLabels = ['Overview', 'Updates', 'Incidents', 'Results'];
const _observerAreas = [
  'Adewole',
  'Balogun-Fulani I',
  'Ajikobi',
  'Balogun Alanamu Central',
  'Balogun Alanamu',
];
