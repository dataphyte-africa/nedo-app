import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../../auth/widgets/auth_back_button.dart';

enum ResultListStatus { offline, submitted }

class ResultDetailsHeader extends StatelessWidget {
  const ResultDetailsHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 42.r,
              height: 42.r,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: const Color(0xFFE9EDF1)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x100F172A),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: AuthBackButton(onPressed: onBack),
            ),
          ),
          Text(
            'Report details',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ResultsStatusTabs extends StatelessWidget {
  const ResultsStatusTabs({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static const labels = ['All Results', 'Offline', 'Submitted'];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 76.h,
      padding: EdgeInsets.all(8.r),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F2F4),
        borderRadius: BorderRadius.circular(24.r),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: _ResultsTab(
                label: labels[index],
                selected: selectedIndex == index,
                onTap: () => onChanged(index),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultsTab extends StatelessWidget {
  const _ResultsTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? AppColors.text : AppColors.muted,
              fontSize: 16.sp,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class ResultsSearchField extends StatelessWidget {
  const ResultsSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64.h,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: AppColors.text, fontSize: 16.sp),
        decoration: InputDecoration(
          hintText: 'Search Location',
          hintStyle: TextStyle(color: AppColors.muted, fontSize: 16.sp),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: AppColors.muted,
            size: 28.sp,
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(horizontal: 18.w),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22.r),
            borderSide: const BorderSide(color: Color(0xFFE1E5EA)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22.r),
            borderSide: const BorderSide(color: Color(0xFFE1E5EA)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22.r),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
          ),
        ),
      ),
    );
  }
}

class ElectionResultListCard extends StatelessWidget {
  const ElectionResultListCard({
    super.key,
    required this.locationName,
    required this.locationLevel,
    String? electionCycle,
    @Deprecated('Use electionCycle') String? electionName,
    required this.occurredAt,
    required this.status,
    required this.onTap,
  }) : electionCycle =
           electionCycle ?? electionName ?? 'Election cycle unavailable';

  final String locationName;
  final String locationLevel;
  final String electionCycle;
  final DateTime? occurredAt;
  final ResultListStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22.r),
        child: Container(
          padding: EdgeInsets.fromLTRB(16.w, 19.h, 16.w, 15.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: const Color(0xFFE9EDF1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                locationName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 19.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 11.h),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      locationLevel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted, fontSize: 16.sp),
                    ),
                  ),
                  Container(
                    width: 9.r,
                    height: 9.r,
                    margin: EdgeInsets.symmetric(horizontal: 12.w),
                    decoration: const BoxDecoration(
                      color: Color(0xFFE1E5EA),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      occurredAt == null
                          ? '--'
                          : _formatResultDate(occurredAt!),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: AppColors.muted, fontSize: 16.sp),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),
              const Divider(height: 1, color: Color(0xFFE5E7EB)),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Image.asset(
                    'assets/images/update_icon.png',
                    width: 25.r,
                    height: 25.r,
                    fit: BoxFit.contain,
                  ),
                  SizedBox(width: 13.w),
                  Expanded(
                    child: Text(
                      electionCycle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  ResultStatusPill(status: status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ResultStatusPill extends StatelessWidget {
  const ResultStatusPill({super.key, required this.status});

  final ResultListStatus status;

  @override
  Widget build(BuildContext context) {
    final submitted = status == ResultListStatus.submitted;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: submitted ? const Color(0xFFE9F8EF) : const Color(0xFFFFF4E7),
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Text(
        submitted ? 'Submitted' : 'Offline',
        style: TextStyle(
          color: submitted ? AppColors.success : const Color(0xFFF97316),
          fontSize: 14.sp,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

String _formatResultDate(DateTime value) {
  final adjusted = toGmtPlusOne(value);
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final day = adjusted.day.toString().padLeft(2, '0');
  return '$day ${months[adjusted.month - 1]} ${adjusted.year} - ${formatTimeOfDay(adjusted.hour, adjusted.minute)}';
}

class ResultCycleCard extends StatelessWidget {
  const ResultCycleCard({super.key, required this.cycle});

  final String cycle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFB9E5F8), width: 1.4),
        boxShadow: const [
          BoxShadow(color: Color(0x102BA7DB), blurRadius: 3, spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Election cycle',
            style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
          ),
          SizedBox(height: 6.h),
          Text(
            cycle,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ResultDetailCard extends StatelessWidget {
  const ResultDetailCard({super.key, required this.title, required this.rows});

  final String title;
  final List<ResultDetailRowData> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 17.h, 14.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 17.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 16.h),
          for (final row in rows) ...[
            ResultDetailRow(data: row),
            SizedBox(height: 16.h),
          ],
        ],
      ),
    );
  }
}

class ResultDetailRowData {
  const ResultDetailRowData({required this.label, required this.value});

  final String label;
  final String value;
}

class ResultDetailRow extends StatelessWidget {
  const ResultDetailRow({super.key, required this.data});

  final ResultDetailRowData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(
            data.label,
            style: TextStyle(color: AppColors.muted, fontSize: 16.sp),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          flex: 6,
          child: Text(
            data.value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class ResultSheetPreviewCard extends StatelessWidget {
  const ResultSheetPreviewCard({super.key, required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13.r),
            child: AspectRatio(
              aspectRatio: 1.65,
              child: Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Center(child: Icon(Icons.broken_image_outlined)),
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Text(
            _mediaFileName(url),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.text, fontSize: 13.sp),
          ),
        ],
      ),
    );
  }
}

String _mediaFileName(String path) {
  final uri = Uri.tryParse(path);
  final name = uri?.pathSegments.lastOrNull ?? path.split('/').last;
  return name.isEmpty ? 'Result sheet image' : name;
}
