import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../app/theme.dart';

class AppUserAvatar extends StatelessWidget {
  const AppUserAvatar({super.key, this.size = 72, this.imageUrl});

  final double size;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final dimension = size.r;
    final normalizedUrl = imageUrl?.trim();
    return Container(
      width: dimension,
      height: dimension,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: normalizedUrl == null || normalizedUrl.isEmpty
          ? _DefaultAvatar(size: size)
          : Image.network(
              normalizedUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _DefaultAvatar(size: size),
            ),
    );
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.person_rounded,
        color: AppColors.primary,
        size: (size * .48).sp,
      ),
    );
  }
}
