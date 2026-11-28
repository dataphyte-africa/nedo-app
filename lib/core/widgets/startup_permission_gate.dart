import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme.dart';
import 'location_permission_sheet.dart';

class StartupPermissionGate extends StatefulWidget {
  const StartupPermissionGate({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  State<StartupPermissionGate> createState() => _StartupPermissionGateState();
}

class _StartupPermissionGateState extends State<StartupPermissionGate> {
  bool _requesting = false;

  List<Permission> get _permissions => [
    Permission.locationWhenInUse,
    Permission.camera,
    Permission.microphone,
    if (defaultTargetPlatform == TargetPlatform.iOS) Permission.photos,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _requestPermissions());
  }

  Future<void> _requestPermissions() async {
    if (kIsWeb || _requesting || !mounted) return;
    _requesting = true;
    try {
      final locationStatus = await Permission.locationWhenInUse.status;
      if (!locationStatus.isGranted && !locationStatus.isLimited) {
        await showLocationPermissionSheet(
          widget.navigatorKey.currentContext ?? context,
        );
      }

      final missing = <Permission>[];
      for (final permission in _permissions) {
        if (permission == Permission.locationWhenInUse) continue;
        final status = await permission.status;
        if (!status.isGranted && !status.isLimited) missing.add(permission);
      }
      if (missing.isEmpty) return;

      final statuses = await missing.request();
      if (!mounted) return;
      final unavailable = statuses.entries
          .where((entry) => !entry.value.isGranted && !entry.value.isLimited)
          .toList();
      if (unavailable.isEmpty) return;

      final permanentlyDenied = unavailable.any(
        (entry) => entry.value.isPermanentlyDenied || entry.value.isRestricted,
      );
      _requesting = false;
      await _showMissingPermissionsDialog(permanentlyDenied: permanentlyDenied);
    } finally {
      _requesting = false;
    }
  }

  Future<void> _showMissingPermissionsDialog({
    required bool permanentlyDenied,
  }) async {
    await showDialog<void>(
      context: widget.navigatorKey.currentContext ?? context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.admin_panel_settings_rounded,
          color: AppColors.primary,
          size: 36,
        ),
        title: const Text('Permissions needed'),
        content: const Text(
          'Location, camera, microphone, and media access are needed to submit complete reports and election results.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              if (permanentlyDenied) {
                await openAppSettings();
              } else {
                await _requestPermissions();
              }
            },
            child: Text(permanentlyDenied ? 'Open settings' : 'Try again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
