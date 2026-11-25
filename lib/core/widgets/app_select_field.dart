import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';

class AppSelectOption<T> {
  const AppSelectOption({required this.value, required this.label});

  final T value;
  final String label;
}

class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.hintText = 'Select an option',
    this.required = false,
    this.showRequiredIndicator = true,
    this.enabled = true,
    this.searchableThreshold = 8,
    this.searchHintText,
  });

  final String label;
  final List<AppSelectOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String hintText;
  final bool required;
  final bool showRequiredIndicator;
  final bool enabled;
  final int searchableThreshold;
  final String? searchHintText;

  bool get _canOpen => enabled && onChanged != null && options.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      key: ValueKey('$label-${value ?? ''}-${options.length}'),
      initialValue: _selectedOption?.value,
      validator: required
          ? (selected) => selected == null ? 'Required' : null
          : null,
      builder: (field) {
        final selected = _selectedOption;
        final border = OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                text: label,
                style: TextStyle(
                  color: _canOpen ? AppColors.text : AppColors.muted,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  if (required && showRequiredIndicator)
                    const TextSpan(
                      text: ' *',
                      style: TextStyle(color: Colors.red),
                    ),
                ],
              ),
            ),
            SizedBox(height: 6.h),
            InkWell(
              borderRadius: BorderRadius.circular(12.r),
              onTap: _canOpen
                  ? () async {
                      final selected = await showModalBottomSheet<T>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        backgroundColor: Colors.transparent,
                        barrierColor: Colors.black.withValues(alpha: .18),
                        builder: (context) => _AppSelectSheet<T>(
                          title: label,
                          options: options,
                          selectedValue: value,
                          searchable: options.length > searchableThreshold,
                          searchHintText: searchHintText ?? 'Search $label',
                        ),
                      );
                      if (selected == null) return;
                      field.didChange(selected);
                      onChanged?.call(selected);
                    }
                  : null,
              child: InputDecorator(
                isEmpty: selected == null,
                decoration: InputDecoration(
                  hintStyle: TextStyle(
                    color: Color(0xFF98A2B3),
                    fontSize: 14.sp,
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 15.w,
                    vertical: 14.h,
                  ),
                  enabledBorder: border,
                  disabledBorder: border,
                  errorBorder: border.copyWith(
                    borderSide: const BorderSide(color: AppColors.danger),
                  ),
                  suffixIcon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: _canOpen ? const Color(0xFF747E8D) : AppColors.muted,
                    size: 24.sp,
                  ),
                  errorText: field.errorText,
                ),
                child: Text(
                  selected?.label ?? hintText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected == null
                        ? const Color(0xFF98A2B3)
                        : AppColors.text,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  AppSelectOption<T>? get _selectedOption {
    for (final option in options) {
      if (option.value == value) return option;
    }
    return null;
  }
}

class _AppSelectSheet<T> extends StatefulWidget {
  const _AppSelectSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.searchable,
    required this.searchHintText,
  });

  final String title;
  final List<AppSelectOption<T>> options;
  final T? selectedValue;
  final bool searchable;
  final String searchHintText;

  @override
  State<_AppSelectSheet<T>> createState() => _AppSelectSheetState<T>();
}

class _AppSelectSheetState<T> extends State<_AppSelectSheet<T>> {
  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();
    final filteredOptions = query.isEmpty
        ? widget.options
        : widget.options
              .where((option) => option.label.toLowerCase().contains(query))
              .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: widget.searchable ? .9 : .28,
      minChildSize: widget.searchable ? .5 : .22,
      maxChildSize: .96,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 18.h, 16.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Select ${widget.title}',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      width: 40.r,
                      height: 40.r,
                      decoration: const BoxDecoration(
                        color: Color(0xFFF4F4F4),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(
                          Icons.close_rounded,
                          color: Color(0xFF555555),
                          size: 22.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.searchable)
                Padding(
                  padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 16.h),
                  child: TextField(
                    controller: searchController,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: widget.searchHintText,
                      hintStyle: TextStyle(
                        color: Color(0xFF727B8A),
                        fontSize: 14.sp,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: Color(0xFF727B8A),
                        size: 21.sp,
                      ),
                      suffixIcon: searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: () {
                                searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 15.w,
                        vertical: 14.h,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(color: Color(0xFFE0E4EA)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: filteredOptions.isEmpty
                    ? const Center(
                        child: Text(
                          'No matches found',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 24.h),
                        itemCount: filteredOptions.length,
                        itemBuilder: (context, index) {
                          final option = filteredOptions[index];
                          final selected = option.value == widget.selectedValue;
                          return InkWell(
                            borderRadius: BorderRadius.circular(12.r),
                            onTap: () => Navigator.pop(context, option.value),
                            child: Container(
                              constraints: BoxConstraints(minHeight: 48.h),
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 10.h,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? const Color(0xFFF0F4F8)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              child: Text(
                                option.label,
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 16.sp,
                                  height: 1.2,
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
