import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../app/theme.dart';

enum HomeReportStatus { upcoming, completed }

class HomeReportCountdown {
  const HomeReportCountdown({
    required this.hours,
    required this.minutes,
    required this.seconds,
  });

  final int hours;
  final int minutes;
  final int seconds;
}

class HomeReportOption {
  const HomeReportOption({
    required this.title,
    required this.subtitle,
    required this.iconAsset,
    required this.onTap,
    this.status = HomeReportStatus.upcoming,
    this.countdown,
    this.countdownTarget,
    this.completedAt,
  });

  final String title;
  final String subtitle;
  final String iconAsset;
  final VoidCallback onTap;
  final HomeReportStatus status;
  final HomeReportCountdown? countdown;
  final DateTime? countdownTarget;
  final String? completedAt;
}

class HomeReportOptionCard extends StatelessWidget {
  const HomeReportOptionCard({super.key, required this.option});

  final HomeReportOption option;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24.r),
      child: InkWell(
        onTap: option.onTap,
        borderRadius: BorderRadius.circular(24.r),
        child: Container(
          constraints: BoxConstraints(minHeight: 80.h),
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24.r),
            border: Border.all(color: const Color(0xFFE1E5EA)),
          ),
          child: Row(
            children: [
              Image.asset(
                option.iconAsset,
                width: 44.r,
                height: 44.r,
                fit: BoxFit.contain,
              ),
              SizedBox(width: 13.w),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                        letterSpacing: -.1,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    _HomeReportStatusLine(option: option),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              _HomeReportTrailing(status: option.status),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeReportStatusLine extends StatefulWidget {
  const _HomeReportStatusLine({required this.option});

  final HomeReportOption option;

  @override
  State<_HomeReportStatusLine> createState() => _HomeReportStatusLineState();
}

class _HomeReportStatusLineState extends State<_HomeReportStatusLine> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void didUpdateWidget(covariant _HomeReportStatusLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.option.countdownTarget != widget.option.countdownTarget) {
      _startCountdown();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    _updateRemaining();
    final target = widget.option.countdownTarget;
    if (target == null || target.difference(DateTime.now()) <= Duration.zero) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });
  }

  void _updateRemaining() {
    final target = widget.option.countdownTarget;
    if (target == null) {
      _remaining = Duration.zero;
      return;
    }
    final difference = target.difference(DateTime.now());
    final next = difference <= Duration.zero ? Duration.zero : difference;
    if (_remaining == next) return;
    if (mounted) {
      setState(() => _remaining = next);
    } else {
      _remaining = next;
    }
    if (next == Duration.zero) _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final option = widget.option;
    if (option.status == HomeReportStatus.completed) {
      return Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Completed '),
            TextSpan(text: option.completedAt ?? option.subtitle),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.muted, fontSize: 13.sp, height: 1.2),
      );
    }

    final countdown = option.countdownTarget != null
        ? (_remaining > Duration.zero
              ? HomeReportCountdown(
                  hours: _remaining.inHours,
                  minutes: _remaining.inMinutes.remainder(60),
                  seconds: _remaining.inSeconds.remainder(60),
                )
              : null)
        : option.countdown;
    if (countdown == null) {
      return Text(
        option.subtitle,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.muted, fontSize: 16.sp, height: 1.2),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          _countdownNumber(_twoDigits(countdown.hours)),
          _countdownUnit(' hr'),
          _countdownSeparator(),
          _countdownNumber(_twoDigits(countdown.minutes)),
          _countdownUnit(' min'),
          _countdownSeparator(),
          _countdownNumber(_twoDigits(countdown.seconds)),
          _countdownUnit(' sec'),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 12.5.sp, height: 1.2),
    );
  }

  TextSpan _countdownNumber(String value) {
    return TextSpan(
      text: value,
      style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500),
    );
  }

  TextSpan _countdownUnit(String value) {
    return TextSpan(
      text: value,
      style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w400),
    );
  }

  TextSpan _countdownSeparator() {
    return TextSpan(
      text: ' : ',
      style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w400),
    );
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

class _HomeReportTrailing extends StatelessWidget {
  const _HomeReportTrailing({required this.status});

  final HomeReportStatus status;

  @override
  Widget build(BuildContext context) {
    if (status == HomeReportStatus.completed) {
      return Container(
        width: 22.r,
        height: 22.r,
        decoration: const BoxDecoration(
          color: Color(0xFF16A34A),
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check_rounded, color: Colors.white, size: 14.sp),
      );
    }

    return Icon(
      Icons.chevron_right_rounded,
      color: AppColors.muted,
      size: 25.sp,
    );
  }
}
