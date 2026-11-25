import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';
import '../../core/widgets/app_user_avatar.dart';

class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    this.imageUrl,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final String? imageUrl;

  static const _items = [
    _NavigationItem(
      label: 'Home',
      activeAsset: 'assets/images/navigation/home_active.png',
      inactiveAsset: 'assets/images/navigation/home_inactive.png',
    ),
    _NavigationItem(
      label: 'Updates',
      activeAsset: 'assets/images/navigation/updates_active.png',
      inactiveAsset: 'assets/images/navigation/updates_inactive.png',
    ),
    _NavigationItem(
      label: 'Results',
      activeAsset: 'assets/images/navigation/archive_active.png',
      inactiveAsset: 'assets/images/navigation/archive_inactive.png',
    ),
    _NavigationItem(
      label: 'Incidents',
      activeAsset: 'assets/images/navigation/incident_active.png',
      inactiveAsset: 'assets/images/navigation/incident_inactive.png',
    ),
    _NavigationItem(label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32.r),
            border: Border.all(color: const Color(0xFFF1F3F5)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x160F172A),
                blurRadius: 22,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(8.r),
            child: Row(
              children: [
                for (var index = 0; index < _items.length; index++)
                  Expanded(
                    child: _NavigationDestination(
                      item: _items[index],
                      selected: currentIndex == index,
                      onTap: () => onSelected(index),
                      showAvatar: index == 4,
                      imageUrl: imageUrl,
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

class _NavigationDestination extends StatelessWidget {
  const _NavigationDestination({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.showAvatar,
    required this.imageUrl,
  });

  final _NavigationItem item;
  final bool selected;
  final VoidCallback onTap;
  final bool showAvatar;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.primary : AppColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(vertical: 8.h),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary.withValues(alpha: .12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(28.r),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 28.r,
                child: showAvatar
                    ? AppUserAvatar(size: 28, imageUrl: imageUrl)
                    : Center(
                        child: Image.asset(
                          selected ? item.activeAsset! : item.inactiveAsset!,
                          width: 24.r,
                          height: 24.r,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),
              SizedBox(height: 4.h),
              Text(
                item.label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12.sp,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    required this.label,
    this.activeAsset,
    this.inactiveAsset,
  });

  final String label;
  final String? activeAsset;
  final String? inactiveAsset;
}
