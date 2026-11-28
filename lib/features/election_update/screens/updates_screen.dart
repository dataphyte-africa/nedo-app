import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/network/error_message.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/compact_floating_action_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/submission_provider.dart';
import '../models/election_update_question.dart';
import '../models/update_list_item.dart';
import '../widgets/updates_components.dart';
import '../../incident/models/incident_submission.dart';
import '../../incident/providers/incident_submission_provider.dart';

class UpdatesScreen extends ConsumerStatefulWidget {
  const UpdatesScreen({super.key, this.formType = electionUpdateFormType});

  final String formType;

  @override
  ConsumerState<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends ConsumerState<UpdatesScreen> {
  final searchController = TextEditingController();
  int selectedPhase = 0;
  int selectedIncidentStatus = 0;
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String get _phaseKey => switch (selectedPhase) {
    1 => 'process',
    2 => 'post',
    _ => 'pre',
  };

  String get _flowType => switch (selectedPhase) {
    1 => electionProcessUpdateType,
    2 => postElectionUpdateType,
    _ => preElectionUpdateType,
  };

  bool get _isIncident => widget.formType == electionIncidentFormType;

  String get _title => _isIncident ? 'Incidents' : 'Updates';

  String get _addLabel => _isIncident ? 'Add incident' : 'Add update';

  String get _historyType => switch (selectedPhase) {
    1 => 'during',
    2 => 'post',
    _ => 'pre',
  };

  @override
  Widget build(BuildContext context) {
    final submissionsAsync = ref.watch(
      incidentSubmissionsProvider(
        IncidentSubmissionQuery(
          formType: widget.formType,
          type: _isIncident ? null : _historyType,
          search: query,
        ),
      ),
    );
    final localSubmissions = ref
        .watch(submissionsProvider)
        .where(
          (item) =>
              item.type == SubmissionType.incident &&
              item.payload['form_type']?.toString() == widget.formType,
        )
        .toList();
    final entries = _entries(
      remoteSubmissions: submissionsAsync.valueOrNull ?? const [],
      localSubmissions: localSubmissions,
    ).where(_matchesCurrentFilter).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 34.h, 24.w, 0),
              child: Text(
                _title,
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
              child: _isIncident
                  ? IncidentStatusTabs(
                      selectedIndex: selectedIncidentStatus,
                      onChanged: (value) =>
                          setState(() => selectedIncidentStatus = value),
                    )
                  : UpdatesPhaseTabs(
                      selectedIndex: selectedPhase,
                      onChanged: (value) =>
                          setState(() => selectedPhase = value),
                    ),
            ),
            SizedBox(height: 28.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: UpdatesSearchField(
                controller: searchController,
                hintText: _isIncident ? 'Search Incidents' : 'Search Location',
                onChanged: (value) => setState(() => query = value),
              ),
            ),
            SizedBox(height: 28.h),
            Expanded(
              child: _UpdatesBody(
                submissionsAsync: submissionsAsync,
                entries: entries,
                emptyTitle: _isIncident
                    ? 'No incidents found'
                    : 'No updates found',
                onRetry: () => ref.invalidate(
                  incidentSubmissionsProvider(
                    IncidentSubmissionQuery(
                      formType: widget.formType,
                      type: _isIncident ? null : _historyType,
                      search: query,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: CompactFloatingActionButton(
        label: _addLabel,
        icon: Icons.add_box_outlined,
        onPressed: () => context.push(
          Uri(
            path: _isIncident ? '/incident/new' : '/election-update/new',
            queryParameters: {
              'type': _isIncident ? electionIncidentFormType : _flowType,
            },
          ).toString(),
        ),
      ),
    );
  }

  List<_UpdateEntry> _entries({
    required List<IncidentSubmission> remoteSubmissions,
    required List<OfflineSubmission> localSubmissions,
  }) {
    return [
      ...localSubmissions.map(
        (submission) => _UpdateEntry(
          item: _localItem(submission),
          onTap: () => context.push(
            '${_isIncident ? '/incident' : '/updates'}/offline/${submission.id}',
            extra: submission,
          ),
        ),
      ),
      ...remoteSubmissions.map(
        (submission) => _UpdateEntry(
          item: _remoteItem(submission),
          onTap: () => context.push(
            '${_isIncident ? '/incident' : '/updates'}/${submission.id}',
            extra: submission,
          ),
        ),
      ),
    ];
  }

  UpdateListItem _remoteItem(IncidentSubmission submission) {
    return UpdateListItem(
      id: submission.id.toString(),
      locationName: submission.locationName.isEmpty
          ? 'Location not available'
          : submission.locationName,
      locationLevel: submission.locationLevel,
      electionCycle: submission.electionCycle.isEmpty
          ? 'Election cycle unavailable'
          : submission.electionCycle,
      occurredAt:
          parseApiDateTime(submission.incidenceTime) ?? submission.createdAt,
      phase: _phaseKeyFor(
        _isIncident
            ? (submission.phase.isEmpty
                  ? submission.phaseLabel
                  : submission.phase)
            : (submission.phase.isEmpty
                  ? (submission.phaseLabel.isEmpty
                        ? submission.category
                        : submission.phaseLabel)
                  : submission.phase),
      ),
      status: UpdateListStatus.submitted,
    );
  }

  UpdateListItem _localItem(OfflineSubmission submission) {
    final payload = submission.payload;
    final resultSource = payload['result_source']?.toString() ?? '';
    return UpdateListItem(
      id: submission.id,
      locationName:
          payload['_location_name']?.toString() ?? 'Location not available',
      locationLevel: resultSource == 'registration_area'
          ? 'Registration Area'
          : 'Polling Unit',
      electionCycle:
          payload['_election_cycle_name']?.toString() ??
          payload['_election_name']?.toString() ??
          'Election cycle unavailable',
      occurredAt:
          parseApiDateTime(payload['incidence_time']) ?? submission.createdAt,
      phase: _phaseKeyFor(
        _isIncident
            ? (payload['phase'] ?? payload['phase_label'])
            : payload['category'],
      ),
      status: submission.status == SubmissionStatus.submitted
          ? UpdateListStatus.submitted
          : UpdateListStatus.inProgress,
    );
  }

  bool _matchesCurrentFilter(_UpdateEntry entry) {
    final location = entry.item.locationName.toLowerCase();
    final matchesStatus =
        !_isIncident ||
        switch (selectedIncidentStatus) {
          1 => entry.item.status != UpdateListStatus.submitted,
          2 => entry.item.status == UpdateListStatus.submitted,
          _ => true,
        };
    final matchesPhase = _isIncident || entry.item.phase == _phaseKey;
    return matchesStatus &&
        matchesPhase &&
        (query.trim().isEmpty || location.contains(query.trim().toLowerCase()));
  }

  String _phaseKeyFor(Object? value) {
    final normalized = value?.toString().trim().toLowerCase() ?? '';
    if (normalized == 'post' || normalized.contains('post-election')) {
      return 'post';
    }
    if (normalized == 'during' ||
        normalized.contains('process') ||
        normalized.contains('during-election')) {
      return 'process';
    }
    if (normalized == 'pre' || normalized.contains('pre-election')) {
      return 'pre';
    }
    return '';
  }
}

class _UpdateEntry {
  const _UpdateEntry({required this.item, required this.onTap});

  final UpdateListItem item;
  final VoidCallback onTap;
}

class _UpdatesBody extends StatelessWidget {
  const _UpdatesBody({
    required this.submissionsAsync,
    required this.entries,
    required this.emptyTitle,
    required this.onRetry,
  });

  final AsyncValue<List<IncidentSubmission>> submissionsAsync;
  final List<_UpdateEntry> entries;
  final String emptyTitle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        await Future<void>.delayed(Duration.zero);
        onRetry();
      },
      child: submissionsAsync.hasError && entries.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(24.w, 10.h, 24.w, 140.h),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        color: AppColors.muted,
                        size: 40,
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        errorMessage(submissionsAsync.error!),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 14.sp,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      AppButton(
                        label: 'Retry',
                        icon: Icons.refresh_rounded,
                        onPressed: onRetry,
                      ),
                    ],
                  ),
                ),
              ],
            )
          : entries.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(24.w, 18.h, 24.w, 140.h),
              children: [
                EmptyState(icon: Icons.event_note_outlined, title: emptyTitle),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 140.h),
              itemCount: entries.length,
              separatorBuilder: (_, __) => SizedBox(height: 18.h),
              itemBuilder: (context, index) {
                final entry = entries[index];
                return ElectionUpdateListCard(
                  item: entry.item,
                  onTap: entry.onTap,
                );
              },
            ),
    );
  }
}
