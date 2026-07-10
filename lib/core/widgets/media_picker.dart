import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/theme.dart';
import 'app_toast.dart';

class MediaPicker extends StatelessWidget {
  const MediaPicker({
    super.key,
    required this.paths,
    required this.onChanged,
    this.video = false,
    this.allowVideo = false,
    this.maxMb = 4,
  });

  final List<String> paths;
  final ValueChanged<List<String>> onChanged;
  final bool video;
  final bool allowVideo;
  final int maxMb;

  Future<void> _pick(BuildContext context) async {
    final picker = ImagePicker();
    final pickVideo = allowVideo
        ? await _chooseMediaType(context)
        : video
        ? true
        : false;
    if (pickVideo == null) return;
    final file = pickVideo
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(source: ImageSource.gallery, imageQuality: 82);
    if (file == null) return;
    final sizeMb = await file.length() / (1024 * 1024);
    if (sizeMb > maxMb && context.mounted) {
      AppToast.error(context, 'Each file must be ${maxMb}MB or smaller.');
      return;
    }
    onChanged([...paths, file.path]);
  }

  Future<bool?> _chooseMediaType(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 18),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Add media',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _MediaTypeTile(
                icon: Icons.image_rounded,
                label: 'Image',
                onTap: () => Navigator.pop(context, false),
              ),
              const SizedBox(height: 8),
              _MediaTypeTile(
                icon: Icons.videocam_rounded,
                label: 'Video',
                onTap: () => Navigator.pop(context, true),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final path in paths)
              Chip(
                label: Text(
                  path.split('/').last,
                  overflow: TextOverflow.ellipsis,
                ),
                onDeleted: () =>
                    onChanged(paths.where((p) => p != path).toList()),
              ),
            ActionChip(
              avatar: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: Text(allowVideo || video ? 'Add media' : 'Add image'),
              backgroundColor: AppColors.primary.withValues(alpha: .08),
              labelStyle: const TextStyle(color: AppColors.primary),
              onPressed: () => _pick(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _MediaTypeTile extends StatelessWidget {
  const _MediaTypeTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.primary.withValues(alpha: .12)),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 12),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
