import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/submission_status_badge.dart';
import '../models/offline_submission.dart';
import '../models/result_submission.dart';
import '../providers/submission_provider.dart';

class ElectionReportListScreen extends ConsumerWidget {
  const ElectionReportListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(resultSubmissionsProvider);
    final localSubmissions = ref
        .watch(submissionsProvider)
        .where((item) => item.type == SubmissionType.electionReport)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/election-report/new'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New result'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(resultSubmissionsProvider.future),
        child: submissionsAsync.when(
          data: (submissions) => submissions.isEmpty && localSubmissions.isEmpty
              ? const _ResultEmptyState()
              : _ResultList(
                  localSubmissions: localSubmissions,
                  submissions: submissions,
                ),
          loading: () => localSubmissions.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _ResultList(
                  localSubmissions: localSubmissions,
                  submissions: const [],
                ),
          error: (error, _) => localSubmissions.isEmpty
              ? _ResultListError(
                  onRetry: () => ref.invalidate(resultSubmissionsProvider),
                )
              : _ResultList(
                  localSubmissions: localSubmissions,
                  submissions: const [],
                ),
        ),
      ),
    );
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList({
    required this.localSubmissions,
    required this.submissions,
  });

  final List<OfflineSubmission> localSubmissions;
  final List<ResultSubmission> submissions;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
      children: [
        ...localSubmissions.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LocalResultCard(item),
          ),
        ),
        ...submissions.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ResultSubmissionCard(item),
          ),
        ),
      ],
    );
  }
}

class _LocalResultCard extends StatelessWidget {
  const _LocalResultCard(this.item);

  final OfflineSubmission item;

  @override
  Widget build(BuildContext context) {
    final election =
        item.payload['_election_name']?.toString() ?? 'Election result';
    return AppCard(
      onTap: () =>
          context.push('/election-report/offline/${item.id}', extra: item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _titleCase(election),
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

class _ResultEmptyState extends StatelessWidget {
  const _ResultEmptyState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 64, 16, 96),
      children: const [
        EmptyState(
          icon: Icons.how_to_vote_rounded,
          title: 'No submitted results yet',
        ),
      ],
    );
  }
}

class _ResultListError extends StatelessWidget {
  const _ResultListError({required this.onRetry});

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
                'Unable to load submitted results',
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

class _ResultSubmissionCard extends StatelessWidget {
  const _ResultSubmissionCard(this.item);

  final ResultSubmission item;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: () => context.push('/election-report/${item.id}', extra: item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titleCase(
              item.electionName.isEmpty ? 'Election result' : item.electionName,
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _InfoChip(
                icon: Icons.schedule_rounded,
                label: item.createdAt == null
                    ? '-'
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
  return normalized.isEmpty ? 'Result source' : _titleCase(normalized);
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
