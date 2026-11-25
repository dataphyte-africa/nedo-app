import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/submission_status_badge.dart';
import '../../incident/providers/incident_submission_provider.dart';
import '../models/offline_submission.dart';
import '../providers/submission_provider.dart';

class OfflineSubmissionDetailScreen extends ConsumerWidget {
  const OfflineSubmissionDetailScreen({
    super.key,
    required this.submissionId,
    required this.fallbackSubmission,
  });

  final String submissionId;
  final OfflineSubmission? fallbackSubmission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submission = ref
        .watch(submissionsProvider)
        .where((item) => item.id == submissionId)
        .firstOrNull;
    final item = submission ?? fallbackSubmission;

    return Scaffold(
      appBar: AppBar(title: const Text('Offline Submission')),
      body: item == null
          ? const Center(
              child: EmptyState(
                icon: Icons.cloud_off_rounded,
                title: 'Offline submission unavailable',
              ),
            )
          : _OfflineSubmissionDetails(item: item),
    );
  }
}

class _OfflineSubmissionDetails extends ConsumerStatefulWidget {
  const _OfflineSubmissionDetails({required this.item});

  final OfflineSubmission item;

  @override
  ConsumerState<_OfflineSubmissionDetails> createState() =>
      _OfflineSubmissionDetailsState();
}

class _OfflineSubmissionDetailsState
    extends ConsumerState<_OfflineSubmissionDetails> {
  bool retrying = false;

  OfflineSubmission get item => widget.item;

  Future<void> _retry() async {
    setState(() => retrying = true);
    try {
      await ref.read(submissionsProvider.notifier).retry(item.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => retrying = false);
    }
  }

  void _edit() {
    final path = item.type == SubmissionType.electionReport
        ? '/election-report/new'
        : '/incident/new';
    final queryParameters = <String, String>{'edit': item.id};
    if (item.type == SubmissionType.incident) {
      queryParameters['type'] =
          item.payload['form_type']?.toString() ?? electionUpdateFormType;
    }
    context.push(Uri(path: path, queryParameters: queryParameters).toString());
  }

  @override
  Widget build(BuildContext context) {
    final title = item.type == SubmissionType.electionReport
        ? item.payload['_election_name']?.toString() ?? 'Election result'
        : item.payload['category']?.toString() ?? 'Incident report';
    final visiblePayload = item.payload.entries
        .where((entry) => !entry.key.startsWith('_'))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _titleCase(title),
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  SubmissionStatusBadge(item.status),
                ],
              ),
              const SizedBox(height: 12),
              _DetailRow(
                label: 'Created',
                value: formatGmtPlusOne(item.createdAt),
              ),
              _DetailRow(label: 'Local ID', value: item.id),
              _DetailRow(label: 'Type', value: _typeLabel(item)),
              if (item.errorMessage?.trim().isNotEmpty == true)
                _DetailRow(label: 'Latest failure', value: item.errorMessage!),
              const SizedBox(height: 12),
              AppButton(
                label: 'Edit saved submission',
                icon: Icons.edit_rounded,
                secondary: true,
                onPressed:
                    item.status == SubmissionStatus.offline ||
                        item.status == SubmissionStatus.failed
                    ? _edit
                    : null,
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Retry upload',
                icon: Icons.refresh_rounded,
                loading: retrying || item.status == SubmissionStatus.syncing,
                onPressed: item.status == SubmissionStatus.syncing
                    ? null
                    : _retry,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const SectionHeader('Submission data'),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            children: [
              for (final entry in visiblePayload)
                _DetailRow(
                  label: _titleCase(entry.key),
                  value: _displayValue(entry.value),
                ),
            ],
          ),
        ),
        if (item.mediaPaths.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionHeader('Local media'),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                for (final path in item.mediaPaths)
                  _DetailRow(label: 'File', value: path),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        const SectionHeader('Failure history'),
        const SizedBox(height: 10),
        AppCard(
          child: item.failureHistory.isEmpty
              ? const Text(
                  'No failed upload attempts yet.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : Column(
                  children: [
                    for (final failure in item.failureHistory)
                      _FailureRow(value: failure),
                  ],
                ),
        ),
      ],
    );
  }
}

class _FailureRow extends StatelessWidget {
  const _FailureRow({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) {
    final separator = value.indexOf('|');
    final date = separator == -1
        ? null
        : DateTime.tryParse(value.substring(0, separator));
    final message = separator == -1 ? value : value.substring(separator + 1);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (date != null)
                  Text(
                    formatGmtPlusOne(date),
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.trim().isEmpty ? '-' : value,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _typeLabel(OfflineSubmission item) {
  if (item.type == SubmissionType.electionReport) return 'Election result';
  final formType =
      item.payload['form_type']?.toString() ?? electionUpdateFormType;
  return _titleCase(formType);
}

String _displayValue(Object? value) {
  if (value is List) return value.map(_displayValue).join(', ');
  if (value is Map) {
    return value.entries
        .map((entry) => '${_titleCase(entry.key.toString())}: ${entry.value}')
        .join(', ');
  }
  return value?.toString() ?? '-';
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
