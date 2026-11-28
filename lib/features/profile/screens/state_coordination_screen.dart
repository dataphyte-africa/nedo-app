import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../auth/providers/auth_provider.dart';
import '../../home/widgets/home_observation_card.dart';
import '../providers/coordinator_observer_provider.dart';
import '../widgets/coordinator_observer_card.dart';
import '../widgets/profile_page_header.dart';

class StateCoordinationScreen extends ConsumerStatefulWidget {
  const StateCoordinationScreen({super.key});

  @override
  ConsumerState<StateCoordinationScreen> createState() =>
      _StateCoordinationScreenState();
}

class _StateCoordinationScreenState
    extends ConsumerState<StateCoordinationScreen> {
  final searchController = TextEditingController();
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final stateName = user?.coordinationState.trim().isNotEmpty == true
        ? user!.coordinationState
        : user?.state.trim().isNotEmpty == true
        ? user!.state
        : 'State';
    final observerQuery = CoordinatorObserverQuery(
      stateId: int.tryParse(user?.stateId ?? ''),
      search: query,
      perPage: 20,
    );
    final summaryAsync = ref.watch(
      coordinatorSummaryProvider(observerQuery.stateId),
    );
    final observersAsync = ref.watch(
      coordinatorObserversProvider(observerQuery),
    );
    final summary = summaryAsync.valueOrNull;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 0),
              child: ProfilePageHeader(
                title: 'Observers in $stateName',
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 22.h, 24.w, 0),
              child: _CoordinationSummaryCard(
                stateName: summary?.stateName.trim().isNotEmpty == true
                    ? summary!.stateName
                    : stateName,
                observerCount:
                    summary?.observers ?? observersAsync.valueOrNull?.total,
                submissionCount: summary?.submissions,
                registrationAreaCount: summary?.registrationAreasCovered,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'State observers',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.push('/profile/state-coordination/observers'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'See all',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 0),
              child: _ObserverSearchField(
                controller: searchController,
                onChanged: (value) => setState(() => query = value),
              ),
            ),
            SizedBox(height: 16.h),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 28.h),
                children: observersAsync.when(
                  loading: () => [
                    const Center(child: CircularProgressIndicator()),
                  ],
                  error: (error, _) => [
                    CoordinatorObserversError(
                      message: errorMessage(error),
                      onRetry: () => ref.invalidate(
                        coordinatorObserversProvider(observerQuery),
                      ),
                    ),
                  ],
                  data: (page) {
                    if (page.items.isEmpty) {
                      return [const _NoObserversFound()];
                    }
                    return [
                      ...page.items
                          .take(6)
                          .map(
                            (observer) => Padding(
                              padding: EdgeInsets.only(bottom: 12.h),
                              child: CoordinatorObserverCard(
                                observer: observer,
                                onTap: () => context.push(
                                  '/profile/state-coordination/observers/${observer.id}',
                                  extra: observer,
                                ),
                              ),
                            ),
                          ),
                    ];
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoordinationSummaryCard extends StatelessWidget {
  const _CoordinationSummaryCard({
    required this.stateName,
    required this.observerCount,
    required this.submissionCount,
    required this.registrationAreaCount,
  });

  final String stateName;
  final int? observerCount;
  final int? submissionCount;
  final int? registrationAreaCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: const Color(0xFFE9EDF1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 84.h,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  homeObservationBackgroundAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 10.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$stateName state coordinator',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 19.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 5.h),
                      Text(
                        'View and monitor observers assigned to your state.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _CoordinationStats(
            observerCount: observerCount,
            submissionCount: submissionCount,
            registrationAreaCount: registrationAreaCount,
          ),
        ],
      ),
    );
  }
}

class _CoordinationStats extends StatelessWidget {
  const _CoordinationStats({
    required this.observerCount,
    required this.submissionCount,
    required this.registrationAreaCount,
  });

  final int? observerCount;
  final int? submissionCount;
  final int? registrationAreaCount;

  @override
  Widget build(BuildContext context) {
    final stats = [
      (observerCount?.toString() ?? '—', 'Observers'),
      (submissionCount?.toString() ?? '—', 'Submissions'),
      (registrationAreaCount?.toString() ?? '—', 'RA'),
    ];

    return SizedBox(
      height: 72.h,
      child: Row(
        children: [
          for (var index = 0; index < stats.length; index++) ...[
            if (index > 0)
              Container(width: 1, height: 54.h, color: const Color(0xFFE8EAED)),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(15.w, 8.h, 10.w, 6.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stats[index].$1,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 21.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      stats[index].$2,
                      style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ObserverSearchField extends StatelessWidget {
  const _ObserverSearchField({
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
      maxLength: 100,
      buildCounter:
          (
            _, {
            required currentLength,
            required maxLength,
            required isFocused,
          }) => null,
      style: TextStyle(color: AppColors.text, fontSize: 16.sp),
      decoration: InputDecoration(
        hintText: 'Search observer name',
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

class _NoObserversFound extends StatelessWidget {
  const _NoObserversFound();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 42.h),
      child: Text(
        'No observers found',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
      ),
    );
  }
}
