import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../models/incident_submission.dart';
import '../providers/incident_submission_provider.dart';

class IncidentListScreen extends ConsumerWidget {
  const IncidentListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(incidentSubmissionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Incident')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/incident/new'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New incident'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(incidentSubmissionsProvider.future),
        child: submissionsAsync.when(
          data: (submissions) => submissions.isEmpty
              ? const _IncidentEmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                  itemBuilder: (context, index) {
                    return _IncidentSubmissionCard(submissions[index]);
                  },
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemCount: submissions.length,
                ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _IncidentListError(
            onRetry: () => ref.invalidate(incidentSubmissionsProvider),
          ),
        ),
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
          title: 'No submitted incidents yet',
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
                'Unable to load submitted incidents',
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
              item.category.isEmpty ? 'Incident Report' : item.category,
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
              item.electionName.isEmpty ? 'Election' : item.electionName,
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
          if (item.description.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              item.description.trim(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.text, height: 1.35),
            ),
          ],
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
  final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '${value.day}/${value.month}/${value.year} $hour:$minute $period';
}

String _sourceLabel(String value) {
  final normalized = value.replaceAll('_', ' ').trim();
  return normalized.isEmpty ? 'Incident source' : _titleCase(normalized);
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
