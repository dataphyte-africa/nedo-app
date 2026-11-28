import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/app/widgets/app_navigation_bar.dart';
import 'package:election_contributor/features/home/models/dashboard_data.dart';
import 'package:election_contributor/features/home/widgets/home_header.dart';
import 'package:election_contributor/features/home/widgets/home_observation_card.dart';
import 'package:election_contributor/features/home/widgets/home_report_option_card.dart';

void main() {
  const stats = DashboardStats(
    totalSubmissions: 18,
    electionDataCount: 6,
    incidentReportCount: 12,
  );

  runApp(
    ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const HomeHeader(name: 'Muhammed Jamiu'),
                  SizedBox(height: 26.h),
                  const HomeObservationCard(
                    pollingUnit: 'Balogun Alanamu Central',
                    lga: 'Ilorin West',
                    state: 'Kwara',
                    stats: stats,
                    loading: false,
                  ),
                  SizedBox(height: 28.h),
                  Text(
                    'What would you like to report?',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      letterSpacing: -.4,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Expanded(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(bottom: 30.h),
                      children: [
                        for (final option in _options) ...[
                          HomeReportOptionCard(option: option),
                          SizedBox(height: 18.h),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: AppNavigationBar(
            currentIndex: 0,
            onSelected: (_) {},
          ),
        ),
      ),
    ),
  );
}

final _options = [
  HomeReportOption(
    title: 'Pre-Election Update',
    subtitle: 'Report polling-unit readiness.',
    iconAsset: 'assets/images/home/report_icons/pre_election_update.png',
    countdownTarget: DateTime.now().add(
      const Duration(hours: 8, minutes: 45, seconds: 30),
    ),
    onTap: _noop,
  ),
  HomeReportOption(
    title: 'Election Process Updates',
    subtitle: 'Record accreditation, voting, & counting.',
    iconAsset: 'assets/images/home/report_icons/election_process.png',
    onTap: _noop,
  ),
  HomeReportOption(
    title: 'Incident Reports',
    subtitle: 'Report anything unusual during voting.',
    iconAsset: 'assets/images/home/report_icons/incident_report.png',
    onTap: _noop,
  ),
  HomeReportOption(
    title: 'Election Results',
    subtitle: 'Submit polling-unit results.',
    iconAsset: 'assets/images/home/report_icons/election_result.png',
    onTap: _noop,
  ),
  HomeReportOption(
    title: 'Post-Election Update',
    subtitle: 'Report activities after voting concludes.',
    iconAsset: 'assets/images/home/report_icons/post_election.png',
    onTap: _noop,
  ),
];

void _noop() {}
