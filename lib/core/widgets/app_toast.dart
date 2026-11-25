import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme.dart';

enum AppToastType { success, error, info }

class AppToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void success(BuildContext context, String message, {String? title}) {
    _show(context, message, AppToastType.success, title: title);
  }

  static void error(BuildContext context, String message, {String? title}) {
    _show(context, message, AppToastType.error, title: title);
  }

  static void info(BuildContext context, String message, {String? title}) {
    _show(context, message, AppToastType.info, title: title);
  }

  static void _show(
    BuildContext context,
    String message,
    AppToastType type, {
    String? title,
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _dismiss();
    final style = _ToastStyle.fromType(type, title: title);

    _entry = OverlayEntry(
      builder: (context) {
        final top = MediaQuery.paddingOf(context).top + 8;
        return Positioned(
          top: top,
          left: 24,
          right: 24,
          child: Semantics(
            liveRegion: true,
            label: '${style.title}. $message',
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: const BoxConstraints(minHeight: 74),
                padding: const EdgeInsets.fromLTRB(15, 12, 8, 12),
                decoration: BoxDecoration(
                  color: style.backgroundColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: style.borderColor),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: style.iconBackgroundColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(style.icon, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            style.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _dismiss,
                      tooltip: 'Dismiss',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 40,
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.text,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_entry!);
    _timer = Timer(const Duration(seconds: 4), _dismiss);
  }

  static void _dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _ToastStyle {
  const _ToastStyle({
    required this.title,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.iconBackgroundColor,
  });

  final String title;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color iconBackgroundColor;

  factory _ToastStyle.fromType(AppToastType type, {String? title}) {
    return switch (type) {
      AppToastType.success => _ToastStyle(
        title: title ?? 'Changes saved',
        icon: Icons.check_rounded,
        backgroundColor: const Color(0xFFF7FFFA),
        borderColor: const Color(0xFF55BD80),
        iconBackgroundColor: const Color(0xFF1FAE5B),
      ),
      AppToastType.error => _ToastStyle(
        title: title ?? 'Something went wrong',
        icon: Icons.priority_high_rounded,
        backgroundColor: const Color(0xFFFFF8F8),
        borderColor: const Color(0xFFE98282),
        iconBackgroundColor: const Color(0xFFE34D4D),
      ),
      AppToastType.info => _ToastStyle(
        title: title ?? 'Please check this',
        icon: Icons.info_outline_rounded,
        backgroundColor: const Color(0xFFF7FBFF),
        borderColor: const Color(0xFF79BCE4),
        iconBackgroundColor: AppColors.primary,
      ),
    };
  }
}
