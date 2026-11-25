import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../models/dashboard_data.dart';

const homeObservationBackgroundAsset =
    'assets/images/home/observation_area_background.png';

class HomeObservationCard extends StatelessWidget {
  const HomeObservationCard({
    super.key,
    required this.pollingUnit,
    required this.lga,
    required this.state,
    required this.stats,
    required this.loading,
  });

  final String pollingUnit;
  final String lga;
  final String state;
  final DashboardStats stats;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final location = [
      lga,
      state,
    ].where((value) => value.trim().isNotEmpty && value != '-').join(', ');

    return Container(
      padding: EdgeInsets.all(4.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: const [
          BoxShadow(
            color: Color(0x100F172A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          _ObservationHero(
            pollingUnit: pollingUnit,
            location: location.isEmpty ? '-' : location,
          ),
          HomeStatsRow(stats: stats, loading: loading),
        ],
      ),
    );
  }
}

class _ObservationHero extends StatelessWidget {
  const _ObservationHero({required this.pollingUnit, required this.location});

  final String pollingUnit;
  final String location;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14.r),
      child: AspectRatio(
        aspectRatio: 744 / 240,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Color(0xFFE5F3FA)),
            Image.asset(
              homeObservationBackgroundAsset,
              fit: BoxFit.fill,
              alignment: Alignment.centerRight,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 14.w, 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30.r,
                        height: 30.r,
                        decoration: BoxDecoration(
                          color: const Color(0x40FFFFFF),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: const Color(0xFF9DD7EE),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.location_on_outlined,
                          color: AppColors.primary,
                          size: 18.sp,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          'YOUR OBSERVATION AREA',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w500,
                            letterSpacing: .2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    pollingUnit,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      height: 1.08,
                    ),
                  ),
                  SizedBox(height: 5.h),
                  Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12.sp,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeStatsRow extends StatelessWidget {
  const HomeStatsRow({super.key, required this.stats, required this.loading});

  final DashboardStats stats;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Submissions', stats.totalSubmissions),
      ('Results', stats.electionDataCount),
      ('Incidents', stats.incidentReportCount),
    ];

    return Row(
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0)
            Container(height: 54.h, width: 1, color: const Color(0xFFE8EAED)),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loading ? '-' : items[index].$2.toString(),
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 22.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    items[index].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
