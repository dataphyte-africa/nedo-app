import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../models/incident_submission.dart';

class IncidentDetailScreen extends StatelessWidget {
  const IncidentDetailScreen({super.key, required this.submission});

  final IncidentSubmission? submission;

  @override
  Widget build(BuildContext context) {
    final item = submission;
    return Scaffold(
      appBar: AppBar(title: const Text('Incident Details')),
      body: item == null
          ? const Center(
              child: EmptyState(
                icon: Icons.report_rounded,
                title: 'Incident details unavailable',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _titleCase(
                          item.category.isEmpty
                              ? 'Incident Report'
                              : item.category,
                        ),
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _DetailRow(label: 'Submission ID', value: '${item.id}'),
                      _DetailRow(
                        label: 'Election',
                        value: _titleCase(
                          item.electionName.isEmpty
                              ? 'Election'
                              : item.electionName,
                        ),
                      ),
                      _DetailRow(
                        label: 'Submitted',
                        value: item.createdAt == null
                            ? '-'
                            : _formatDate(item.createdAt!),
                      ),
                      _DetailRow(
                        label: 'Incident time',
                        value: item.incidenceTime.isEmpty
                            ? '-'
                            : item.incidenceTime,
                      ),
                      _DetailRow(
                        label: 'Source',
                        value: _sourceLabel(item.resultSource),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader('Description'),
                const SizedBox(height: 10),
                AppCard(
                  child: Text(
                    item.description.trim().isEmpty
                        ? 'No description provided.'
                        : item.description.trim(),
                    style: const TextStyle(
                      color: AppColors.text,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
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
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w800,
              ),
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
