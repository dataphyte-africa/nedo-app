import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

enum AppToastType { success, error, info }

class AppToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void success(BuildContext context, String message) {
    _show(context, message, AppToastType.success);
  }

  static void error(BuildContext context, String message) {
    _show(context, message, AppToastType.error);
  }

  static void info(BuildContext context, String message) {
    _show(context, message, AppToastType.info);
  }

  static void _show(BuildContext context, String message, AppToastType type) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _timer?.cancel();
    _entry?.remove();

    final color = switch (type) {
      AppToastType.success => AppColors.success,
      AppToastType.error => AppColors.danger,
      AppToastType.info => AppColors.primary,
    };
    final icon = switch (type) {
      AppToastType.success => Icons.check_circle_rounded,
      AppToastType.error => Icons.error_rounded,
      AppToastType.info => Icons.info_rounded,
    };

    _entry = OverlayEntry(
      builder: (context) {
        return Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).padding.bottom + 20,
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .18),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          message,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_entry!);
    _timer = Timer(const Duration(seconds: 3), () {
      _entry?.remove();
      _entry = null;
    });
  }
}
