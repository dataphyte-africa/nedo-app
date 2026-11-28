import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/coordinator_observer_provider.dart';
import '../widgets/coordinator_observer_card.dart';
import '../widgets/profile_page_header.dart';

class StateObserversScreen extends ConsumerStatefulWidget {
  const StateObserversScreen({super.key});

  @override
  ConsumerState<StateObserversScreen> createState() =>
      _StateObserversScreenState();
}

class _StateObserversScreenState extends ConsumerState<StateObserversScreen> {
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
    );
    final observersAsync = ref.watch(
      coordinatorObserversProvider(observerQuery),
    );
    final observersController = ref.read(
      coordinatorObserversProvider(observerQuery).notifier,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 0),
              child: ProfilePageHeader(
                title: '$stateName State Observers Overview',
                onBack: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.extentAfter < 260) {
                    unawaited(observersController.loadNextPage());
                  }
                  return false;
                },
                child: ListView(
                  padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 28.h),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _ObserverSearchField(
                            controller: searchController,
                            onChanged: (value) => setState(() => query = value),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        _ObserverFilterButton(onPressed: () {}),
                      ],
                    ),
                    SizedBox(height: 24.h),
                    ...observersAsync.when(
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
                          ...page.items.map(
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
                          if (observersController.isLoadingMore)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                        ];
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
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

class _ObserverFilterButton extends StatelessWidget {
  const _ObserverFilterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48.r,
      height: 48.r,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: Colors.white,
          side: const BorderSide(color: Color(0xFFDDE3E9)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
        ),
        child: Icon(Icons.tune_rounded, color: AppColors.muted, size: 23.sp),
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
