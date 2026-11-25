import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/app/widgets/app_navigation_bar.dart';
import 'package:election_contributor/features/election_report/models/result_submission.dart';
import 'package:election_contributor/features/election_report/screens/election_report_detail_screen.dart';
import 'package:election_contributor/features/election_report/widgets/result_list_components.dart';

void main() {
  runApp(
    ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const ResultsPreview(),
      ),
    ),
  );
}

class ResultsPreview extends StatefulWidget {
  const ResultsPreview({super.key});

  @override
  State<ResultsPreview> createState() => _ResultsPreviewState();
}

class _ResultsPreviewState extends State<ResultsPreview> {
  final searchController = TextEditingController();
  int selectedTab = 1;
  String query = '';
  bool showDetails = false;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (showDetails) {
      return ElectionReportDetailScreen(submission: sampleResult);
    }

    final items = _items.where((item) {
      final tabMatches = switch (selectedTab) {
        1 => item.status == ResultListStatus.offline,
        2 => item.status == ResultListStatus.submitted,
        _ => true,
      };
      return tabMatches &&
          (query.trim().isEmpty ||
              item.locationName.toLowerCase().contains(query.toLowerCase()));
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 34.h, 24.w, 0),
              child: Text(
                'Results',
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
              child: ResultsStatusTabs(
                selectedIndex: selectedTab,
                onChanged: (value) => setState(() => selectedTab = value),
              ),
            ),
            SizedBox(height: 28.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: ResultsSearchField(
                controller: searchController,
                onChanged: (value) => setState(() => query = value),
              ),
            ),
            SizedBox(height: 28.h),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 120.h),
                itemCount: items.length,
                separatorBuilder: (_, __) => SizedBox(height: 20.h),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return ElectionResultListCard(
                    locationName: item.locationName,
                    locationLevel: item.locationLevel,
                    electionName: item.electionName,
                    occurredAt: item.occurredAt,
                    status: item.status,
                    onTap: () => setState(() => showDetails = true),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: 2,
        onSelected: (_) {},
      ),
    );
  }
}

class _PreviewResultItem {
  const _PreviewResultItem({
    required this.locationName,
    required this.locationLevel,
    required this.electionName,
    required this.occurredAt,
    required this.status,
  });

  final String locationName;
  final String locationLevel;
  final String electionName;
  final DateTime occurredAt;
  final ResultListStatus status;
}

final _items = [
  _PreviewResultItem(
    locationName: 'Balogun Alanamu Central',
    locationLevel: 'Registration Area',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    status: ResultListStatus.offline,
  ),
  _PreviewResultItem(
    locationName: 'Balogun Alanamu Central',
    locationLevel: 'Registration Area',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    status: ResultListStatus.offline,
  ),
  _PreviewResultItem(
    locationName: 'Balogun Alanamu Central',
    locationLevel: 'Registration Area',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    status: ResultListStatus.offline,
  ),
];

final sampleResult = ResultSubmission(
  id: 1,
  formType: 'election_result',
  resultSource: 'polling_unit',
  electionName: '2027 presidential election',
  electionCycle: '2027 presidential election',
  locationName: 'Asa local government',
  locationLevel: 'Polling Unit',
  state: 'Kwara',
  lga: 'Asa',
  registeredVoters: 5674,
  accreditedVoters: 4678,
  validVotes: 4467,
  rejectedVotes: 24,
  totalVotes: 4238,
  partyVotes: const [
    ResultPartyVote(party: 'APC', votes: 2637),
    ResultPartyVote(party: 'PDP', votes: 647),
    ResultPartyVote(party: 'LP', votes: 1469),
    ResultPartyVote(party: 'NNPP', votes: 546),
  ],
  createdAt: DateTime.utc(2027, 1, 16, 7, 35),
  resultSheetUrls: const [],
);
