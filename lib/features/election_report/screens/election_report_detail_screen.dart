import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/section_header.dart';
import '../models/result_submission.dart';

class ElectionReportDetailScreen extends StatelessWidget {
  const ElectionReportDetailScreen({super.key, required this.submission});

  final ResultSubmission? submission;

  @override
  Widget build(BuildContext context) {
    final item = submission;
    return Scaffold(
      appBar: AppBar(title: const Text('Result Details')),
      body: item == null
          ? const Center(
              child: EmptyState(
                icon: Icons.how_to_vote_rounded,
                title: 'Result details unavailable',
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
                          item.electionName.isEmpty
                              ? 'Election result'
                              : item.electionName,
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
                        label: 'Submitted',
                        value: item.createdAt == null
                            ? '-'
                            : _formatDate(item.createdAt!),
                      ),
                      _DetailRow(
                        label: 'Source',
                        value: _sourceLabel(item.resultSource),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader('Vote totals'),
                const SizedBox(height: 10),
                AppCard(
                  child: Column(
                    children: [
                      _DetailRow(
                        label: 'Registered voters',
                        value: formatCount(item.registeredVoters),
                      ),
                      _DetailRow(
                        label: 'Accredited voters',
                        value: formatCount(item.accreditedVoters),
                      ),
                      _DetailRow(
                        label: 'Valid votes',
                        value: formatCount(item.validVotes),
                      ),
                      _DetailRow(
                        label: 'Rejected votes',
                        value: formatCount(item.rejectedVotes),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const SectionHeader('Party votes'),
                const SizedBox(height: 10),
                AppCard(
                  child: item.partyVotes.isEmpty
                      ? const Text(
                          'No party votes available.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : Column(
                          children: [
                            for (final partyVote in item.partyVotes)
                              _DetailRow(
                                label: _titleCase(partyVote.party),
                                value: formatCount(partyVote.votes),
                              ),
                          ],
                        ),
                ),
                if (item.resultSheetUrls.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader('Result sheets'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final url in item.resultSheetUrls)
                        _ResultSheet(url: url),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _ResultSheet extends StatelessWidget {
  const _ResultSheet({required this.url});

  final String url;

  Future<void> _showPreview(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            SizedBox(
              width: double.infinity,
              height: MediaQuery.sizeOf(dialogContext).height * .78,
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 5,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text(
                      'Unable to load result sheet',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                tooltip: 'Close preview',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open result sheet preview',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showPreview(context),
        child: Ink(
          width: 108,
          height: 108,
          decoration: BoxDecoration(
            color: AppColors.background,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  url,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : const Center(child: CircularProgressIndicator()),
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: AppColors.muted,
                  ),
                ),
                const Positioned(
                  right: 6,
                  bottom: 6,
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: Colors.black54,
                    child: Icon(
                      Icons.open_in_full_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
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
  return formatGmtPlusOne(value);
}

String _sourceLabel(String value) {
  final normalized = value.replaceAll('_', ' ').trim();
  return normalized.isEmpty ? 'Result source' : _titleCase(normalized);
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
