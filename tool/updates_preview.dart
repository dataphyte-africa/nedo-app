import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/app/widgets/app_navigation_bar.dart';
import 'package:election_contributor/features/election_update/models/update_list_item.dart';
import 'package:election_contributor/features/election_update/widgets/updates_components.dart';

void main() {
  runApp(
    ScreenUtilInit(
      designSize: const Size(428, 926),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const UpdatesPreview(),
      ),
    ),
  );
}

class UpdatesPreview extends StatefulWidget {
  const UpdatesPreview({super.key});

  @override
  State<UpdatesPreview> createState() => _UpdatesPreviewState();
}

class _UpdatesPreviewState extends State<UpdatesPreview> {
  final searchController = TextEditingController();
  int selectedPhase = 0;
  String query = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items
        .where((item) => item.phase == _phaseKey)
        .where(
          (item) =>
              query.trim().isEmpty ||
              item.locationName.toLowerCase().contains(
                query.trim().toLowerCase(),
              ),
        )
        .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 34.h, 24.w, 0),
              child: Text(
                'Updates',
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
              child: UpdatesPhaseTabs(
                selectedIndex: selectedPhase,
                onChanged: (value) => setState(() => selectedPhase = value),
              ),
            ),
            SizedBox(height: 28.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: UpdatesSearchField(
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
                itemBuilder: (context, index) =>
                    ElectionUpdateListCard(item: items[index], onTap: () {}),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_box_outlined),
        label: const Text('Add update'),
      ),
      bottomNavigationBar: AppNavigationBar(
        currentIndex: 1,
        onSelected: (_) {},
      ),
    );
  }

  String get _phaseKey => switch (selectedPhase) {
    1 => 'process',
    2 => 'post',
    _ => 'pre',
  };
}

final _items = [
  UpdateListItem(
    locationName: 'Balogun Alanamu Central',
    locationLevel: 'Registration Area',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    phase: 'pre',
    status: UpdateListStatus.inProgress,
  ),
  UpdateListItem(
    locationName: 'Queen Elizabeth School Ilorin (Units I & II)',
    locationLevel: 'Polling Unit',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    phase: 'pre',
    status: UpdateListStatus.submitted,
  ),
  UpdateListItem(
    locationName: 'Queen Elizabeth School Ilorin (Units I & II)',
    locationLevel: 'Polling Unit',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    phase: 'pre',
    status: UpdateListStatus.submitted,
  ),
  UpdateListItem(
    locationName: 'Queen Elizabeth School Ilorin (Units I & II)',
    locationLevel: 'Polling Unit',
    electionName: '2027 presidential election',
    occurredAt: DateTime.utc(2027, 1, 16, 7, 35),
    phase: 'pre',
    status: UpdateListStatus.submitted,
  ),
];
