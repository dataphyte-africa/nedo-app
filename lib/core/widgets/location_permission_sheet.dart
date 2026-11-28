import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme.dart';
import '../network/error_message.dart';
import 'app_toast.dart';

Future<bool> showLocationPermissionSheet(BuildContext context) async {
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const LocationPermissionSheet(),
      ) ??
      false;
}

bool isLocationPermissionError(Object error) {
  return errorMessage(error).toLowerCase().contains('location permission');
}

class LocationPermissionSheet extends StatelessWidget {
  const LocationPermissionSheet({super.key});

  Future<void> _updateLocation(BuildContext context) async {
    try {
      final status = await Permission.locationWhenInUse.request();
      if (!context.mounted) return;
      if (status.isGranted || status.isLimited) {
        Navigator.of(context).pop(true);
        return;
      }
      if (status.isPermanentlyDenied || status.isRestricted) {
        await openAppSettings();
      }
      if (context.mounted) Navigator.of(context).pop(false);
    } catch (error) {
      if (context.mounted) {
        AppToast.error(context, errorMessage(error));
        Navigator.of(context).pop(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 40.r,
                height: 40.r,
                decoration: const BoxDecoration(
                  color: Color(0xFFF4F4F4),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(Icons.close_rounded, size: 22.sp),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Image.asset(
              'assets/images/location_permission.png',
              width: 155.r,
              height: 155.r,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 24.h),
            Text(
              'Update your location',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 23.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              'Allow location access to continue submitting\nupdates and reports',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 16.sp,
                height: 1.45,
              ),
            ),
            SizedBox(height: 30.h),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => _updateLocation(context),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: Size.fromHeight(52.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text(
                  'Update location',
                  style: TextStyle(fontSize: 16.sp),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
