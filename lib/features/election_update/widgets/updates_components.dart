import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../models/update_list_item.dart';

class UpdatesPhaseTabs extends StatelessWidget {
  const UpdatesPhaseTabs({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static const labels = ['Pre-Election', 'Election process', 'Post-election'];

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
              child: _UpdatesPhaseTab(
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

class IncidentStatusTabs extends StatelessWidget {
  const IncidentStatusTabs({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  static const labels = ['All reports', 'Offline', 'Submitted'];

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
              child: _UpdatesPhaseTab(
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

class _UpdatesPhaseTab extends StatelessWidget {
  const _UpdatesPhaseTab({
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
              fontSize: 13.sp,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class UpdatesSearchField extends StatelessWidget {
  const UpdatesSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.hintText = 'Search Location',
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64.h,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        inputFormatters: [LengthLimitingTextInputFormatter(100)],
        textInputAction: TextInputAction.search,
        style: TextStyle(color: AppColors.text, fontSize: 16.sp),
        decoration: InputDecoration(
          hintText: hintText,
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

class ElectionUpdateListCard extends StatelessWidget {
  const ElectionUpdateListCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final UpdateListItem item;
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
          padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 16.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(color: const Color(0xFFE4E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.locationName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 19.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                ),
              ),
              SizedBox(height: 12.h),
              _UpdateMetaLine(item: item),
              SizedBox(height: 17.h),
              const Divider(height: 1, color: Color(0xFFE5E7EB)),
              SizedBox(height: 15.h),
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
                      item.electionCycle,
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
                  UpdateStatusPill(item.status),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateMetaLine extends StatelessWidget {
  const _UpdateMetaLine({required this.item});

  final UpdateListItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            item.locationLevel,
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
            _formatUpdateDate(item.occurredAt),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: AppColors.muted, fontSize: 16.sp),
          ),
        ),
      ],
    );
  }
}

class UpdateStatusPill extends StatelessWidget {
  const UpdateStatusPill(this.status, {super.key});

  final UpdateListStatus status;

  @override
  Widget build(BuildContext context) {
    final submitted = status == UpdateListStatus.submitted;
    final color = submitted ? AppColors.success : const Color(0xFFF97316);
    final background = submitted
        ? const Color(0xFFE9F8EF)
        : const Color(0xFFFFF4E7);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 15.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Text(
        submitted ? 'Submitted' : 'In progress',
        style: TextStyle(
          color: color,
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

String _formatUpdateDate(DateTime? value) {
  if (value == null) return '--';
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
