import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/empty_state.dart';
import '../models/result_submission.dart';
import '../widgets/result_list_components.dart';

class ElectionReportDetailScreen extends StatelessWidget {
  const ElectionReportDetailScreen({super.key, required this.submission});

  final ResultSubmission? submission;

  @override
  Widget build(BuildContext context) {
    final item = submission;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: item == null
            ? const Center(
                child: EmptyState(
                  icon: Icons.how_to_vote_rounded,
                  title: 'Result details unavailable',
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(24.w, 10.h, 24.w, 0),
                    child: ResultDetailsHeader(
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(24.w, 28.h, 24.w, 28.h),
                      children: [
                        ResultCycleCard(
                          cycle: item.electionCycle.isEmpty
                              ? 'Election cycle unavailable'
                              : item.electionCycle,
                        ),
                        SizedBox(height: 18.h),
                        ResultDetailCard(
                          title: 'Election Information',
                          rows: [
                            ResultDetailRowData(
                              label: 'Result source',
                              value: _sourceLabel(item.resultSource),
                            ),
                            ResultDetailRowData(
                              label: _locationLabel(item.locationLevel),
                              value: item.locationName.isEmpty
                                  ? 'Location unavailable'
                                  : item.locationName,
                            ),
                            ResultDetailRowData(
                              label: 'State',
                              value: item.state.isEmpty ? '-' : item.state,
                            ),
                            ResultDetailRowData(
                              label: 'LGA',
                              value: item.lga.isEmpty ? '-' : item.lga,
                            ),
                          ],
                        ),
                        SizedBox(height: 18.h),
                        ResultDetailCard(
                          title: 'Voter Statistics',
                          rows: [
                            ResultDetailRowData(
                              label: 'Registered Voters',
                              value: formatCount(item.registeredVoters),
                            ),
                            ResultDetailRowData(
                              label: 'Accredited Voters',
                              value: formatCount(item.accreditedVoters),
                            ),
                            ResultDetailRowData(
                              label: 'Valid Votes',
                              value: formatCount(item.validVotes),
                            ),
                            ResultDetailRowData(
                              label: 'Rejected Votes',
                              value: formatCount(item.rejectedVotes),
                            ),
                            ResultDetailRowData(
                              label: 'Total Votes',
                              value: formatCount(item.totalVotes),
                            ),
                          ],
                        ),
                        SizedBox(height: 18.h),
                        _PartyDistributionCard(item: item),
                        for (final url in item.resultSheetUrls) ...[
                          SizedBox(height: 18.h),
                          ResultSheetPreviewCard(url: url),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _PartyDistributionCard extends StatelessWidget {
  const _PartyDistributionCard({required this.item});

  final ResultSubmission item;

  @override
  Widget build(BuildContext context) {
    final total = item.partyVotes.fold<int>(0, (sum, vote) => sum + vote.votes);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 17.h, 14.w, 12.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Part vote distribution',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 16.h),
          if (item.partyVotes.isEmpty)
            Text(
              'No party votes available.',
              style: TextStyle(color: AppColors.muted, fontSize: 15.sp),
            )
          else
            for (final partyVote in item.partyVotes) ...[
              ResultDetailRow(
                data: ResultDetailRowData(
                  label: partyVote.party,
                  value: formatCount(partyVote.votes),
                ),
              ),
              SizedBox(height: 16.h),
            ],
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 9.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: const Color(0xFFB9E5F8), width: 1.4),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Total Party Votes',
                    style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                  ),
                ),
                Text(
                  formatCount(total),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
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

String _locationLabel(String value) {
  final normalized = value.trim().toLowerCase();
  if (normalized.contains('registration')) return 'Registration Area';
  return 'Polling unit';
}

String _sourceLabel(String value) {
  final normalized = value.replaceAll('_', ' ').trim();
  if (normalized.isEmpty) return 'Polling Unit';
  return normalized
      .split(RegExp(r'\s+'))
      .map(
        (word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}',
      )
      .join(' ');
}
