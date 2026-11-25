import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';

Future<String?> showIncidentReportSearchSheet(
  BuildContext context, {
  required String title,
  required String searchHint,
  required List<String> items,
  String? selectedValue,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .2),
    builder: (context) => IncidentReportSearchSheet(
      title: title,
      searchHint: searchHint,
      items: items,
      selectedValue: selectedValue,
    ),
  );
}

class IncidentReportSearchSheet extends StatefulWidget {
  const IncidentReportSearchSheet({
    super.key,
    required this.title,
    required this.searchHint,
    required this.items,
    this.selectedValue,
  });

  final String title;
  final String searchHint;
  final List<String> items;
  final String? selectedValue;

  @override
  State<IncidentReportSearchSheet> createState() =>
      _IncidentReportSearchSheetState();
}

class _IncidentReportSearchSheetState extends State<IncidentReportSearchSheet> {
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();
    final visibleItems = query.isEmpty
        ? widget.items
        : widget.items
              .where((item) => item.toLowerCase().contains(query))
              .toList();

    return DraggableScrollableSheet(
      initialChildSize: .9,
      minChildSize: .5,
      maxChildSize: .96,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 42.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 16.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.title,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    _SheetCloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 14.h),
                child: TextField(
                  controller: searchController,
                  autofocus: widget.items.length > 8,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: Icon(Icons.search_rounded, size: 21.sp),
                    suffixIcon: searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: visibleItems.isEmpty
                    ? Center(
                        child: Text(
                          'No matches found',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                        itemCount: visibleItems.length,
                        separatorBuilder: (_, __) => SizedBox(height: 2.h),
                        itemBuilder: (context, index) {
                          final item = visibleItems[index];
                          final selected = item == widget.selectedValue;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: () => Navigator.pop(context, item),
                            child: Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 13.h,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFF0F5F9)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                item,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w500,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SheetCloseButton extends StatelessWidget {
  const _SheetCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF4F4F4),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: 'Close',
        onPressed: onPressed,
        icon: Icon(Icons.close_rounded, size: 21.sp),
      ),
    );
  }
}
