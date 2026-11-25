import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/compact_floating_action_button.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/submission_status_badge.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/submission_provider.dart';
import '../models/incident_submission.dart';
import '../providers/incident_submission_provider.dart';

class IncidentListScreen extends ConsumerStatefulWidget {
  const IncidentListScreen({super.key});

  @override
  ConsumerState<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends ConsumerState<IncidentListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  static const _tabs = [
    _IncidentListTab(label: 'Update', formType: electionUpdateFormType),
    _IncidentListTab(label: 'Incident', formType: electionIncidentFormType),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Updates/Incidents'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w800),
          tabs: _tabs.map((tab) => Tab(text: tab.label)).toList(),
        ),
      ),
      floatingActionButton: CompactFloatingActionButton(
        label: 'New report',
        icon: Icons.add_rounded,
        onPressed: () {
          final reportType = _tabs[_tabController.index].formType;
          context.go(
            Uri(
              path: '/incident/new',
              queryParameters: {'type': reportType},
            ).toString(),
          );
        },
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs
            .map((tab) => _IncidentTabBody(formType: tab.formType))
            .toList(),
      ),
    );
  }
}

class _IncidentListTab {
  const _IncidentListTab({required this.label, required this.formType});

  final String label;
  final String formType;
}

class _IncidentTabBody extends ConsumerWidget {
  const _IncidentTabBody({required this.formType});

  final String formType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(
      incidentSubmissionsProvider(IncidentSubmissionQuery(formType: formType)),
    );
    final localSubmissions = ref
        .watch(submissionsProvider)
        .where(
          (item) =>
              item.type == SubmissionType.incident &&
              (item.payload['form_type']?.toString() ??
                      electionUpdateFormType) ==
                  formType,
        )
        .toList();

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(
        incidentSubmissionsProvider(
          IncidentSubmissionQuery(formType: formType),
        ).future,
      ),
      child: submissionsAsync.when(
        data: (submissions) => submissions.isEmpty && localSubmissions.isEmpty
            ? const _IncidentEmptyState()
            : _IncidentList(
                localSubmissions: localSubmissions,
                submissions: submissions,
              ),
        loading: () => localSubmissions.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _IncidentList(
                localSubmissions: localSubmissions,
                submissions: const [],
              ),
        error: (error, _) => localSubmissions.isEmpty
            ? _IncidentListError(
                onRetry: () => ref.invalidate(
                  incidentSubmissionsProvider(
                    IncidentSubmissionQuery(formType: formType),
                  ),
                ),
              )
            : _IncidentList(
                localSubmissions: localSubmissions,
                submissions: const [],
              ),
      ),
    );
  }
}

class _IncidentList extends StatelessWidget {
  const _IncidentList({
    required this.localSubmissions,
    required this.submissions,
  });

  final List<OfflineSubmission> localSubmissions;
  final List<IncidentSubmission> submissions;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        ...localSubmissions.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LocalIncidentCard(item),
          ),
        ),
        ...submissions.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _IncidentSubmissionCard(item),
          ),
        ),
      ],
    );
  }
}

class _LocalIncidentCard extends StatelessWidget {
  const _LocalIncidentCard(this.item);

  final OfflineSubmission item;

  @override
  Widget build(BuildContext context) {
    final category =
        item.payload['category']?.toString() ?? 'Updates/Incidents';
    final electionCycle =
        item.payload['_election_cycle_name']?.toString() ??
        item.payload['_election_name']?.toString() ??
        'Election cycle unavailable';
    return AppCard(
      onTap: () => context.push('/incident/offline/${item.id}', extra: item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _titleCase(category),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              SubmissionStatusBadge(item.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _titleCase(electionCycle),
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _InfoChip(
            icon: Icons.schedule_rounded,
            label: _formatDate(item.createdAt),
          ),
        ],
      ),
    );
  }
}

class _IncidentEmptyState extends StatelessWidget {
  const _IncidentEmptyState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 64, 16, 96),
      children: const [
        EmptyState(
          icon: Icons.report_rounded,
          title: 'No submitted reports yet',
        ),
      ],
    );
  }
}

class _IncidentListError extends StatelessWidget {
  const _IncidentListError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 72, 16, 96),
      children: [
        AppCard(
          child: Column(
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: AppColors.muted,
                size: 42,
              ),
              const SizedBox(height: 12),
              const Text(
                'Unable to load submitted reports',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: 'Retry',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IncidentSubmissionCard extends StatelessWidget {
  const _IncidentSubmissionCard(this.item);

  final IncidentSubmission item;
  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/incident/${item.id}', extra: item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titleCase(
              item.category.isEmpty ? 'Updates/Incidents' : item.category,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _titleCase(
              item.electionCycle.isEmpty
                  ? 'Election cycle unavailable'
                  : item.electionCycle,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.schedule_rounded,
                label: item.createdAt == null
                    ? (item.incidenceTime.isEmpty ? '-' : item.incidenceTime)
                    : _formatDate(item.createdAt!),
              ),
              _InfoChip(
                icon: Icons.place_rounded,
                label: _sourceLabel(item.resultSource),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime value) {
  return formatGmtPlusOne(value);
}

String _sourceLabel(String value) {
  final normalized = value.replaceAll('_', ' ').trim();
  return normalized.isEmpty ? 'Report source' : _titleCase(normalized);
}

String _titleCase(String value) {
  return value
      .trim()
      .split(RegExp(r'\s+|_+'))
      .where((word) => word.isNotEmpty)
      .map((word) {
        if (word.length == 1) return word.toUpperCase();
        return '${word[0].toUpperCase()}${word.substring(1)}';
      })
      .join(' ');
}
