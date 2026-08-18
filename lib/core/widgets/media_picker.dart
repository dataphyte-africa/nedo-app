import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/theme.dart';
import '../utils/file_comparison.dart';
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
    final action = await _chooseMediaAction(context);
    if (action == null) return;
    XFile? file;
    try {
      file = action.isVideo
          ? await picker.pickVideo(source: action.source)
          : await picker.pickImage(source: action.source, imageQuality: 82);
    } catch (_) {
      if (context.mounted) {
        AppToast.error(
          context,
          action.source == ImageSource.camera
              ? 'Unable to open the camera.'
              : 'Unable to open the media library.',
        );
      }
      return;
    }
    if (file == null) return;
    final sizeMb = await file.length() / (1024 * 1024);
    if (sizeMb > maxMb && context.mounted) {
      AppToast.error(context, 'Each file must be ${maxMb}MB or smaller.');
      return;
    }
    for (final selectedPath in paths) {
      if (await filesHaveSameContent(file.path, selectedPath)) {
        if (context.mounted) {
          AppToast.info(context, 'This file is already selected.');
        }
        return;
      }
    }
    final persistedPath = await _persistPickedFile(file);
    onChanged([...paths, persistedPath]);
  }

  Future<String> _persistPickedFile(XFile file) async {
    final source = File(file.path);
    final directory = await getApplicationDocumentsDirectory();
    final uploadsDirectory = Directory('${directory.path}/media_uploads');
    if (!await uploadsDirectory.exists()) {
      await uploadsDirectory.create(recursive: true);
    }
    final extension = file.name.contains('.')
        ? '.${file.name.split('.').last}'
        : '';
    final targetPath =
        '${uploadsDirectory.path}/media_${DateTime.now().microsecondsSinceEpoch}$extension';
    return source.copy(targetPath).then((saved) => saved.path);
  }

  Future<_MediaPickAction?> _chooseMediaAction(BuildContext context) {
    return showModalBottomSheet<_MediaPickAction>(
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
                icon: Icons.camera_alt_rounded,
                label: video ? 'Record video' : 'Take photo',
                onTap: () => Navigator.pop(
                  context,
                  video
                      ? _MediaPickAction.recordVideo
                      : _MediaPickAction.takePhoto,
                ),
              ),
              const SizedBox(height: 8),
              _MediaTypeTile(
                icon: Icons.photo_library_rounded,
                label: video ? 'Choose video' : 'Choose photo',
                onTap: () => Navigator.pop(
                  context,
                  video
                      ? _MediaPickAction.chooseVideo
                      : _MediaPickAction.choosePhoto,
                ),
              ),
              if (allowVideo && !video) ...[
                const SizedBox(height: 8),
                _MediaTypeTile(
                  icon: Icons.videocam_rounded,
                  label: 'Record video',
                  onTap: () =>
                      Navigator.pop(context, _MediaPickAction.recordVideo),
                ),
                const SizedBox(height: 8),
                _MediaTypeTile(
                  icon: Icons.video_library_rounded,
                  label: 'Choose video',
                  onTap: () =>
                      Navigator.pop(context, _MediaPickAction.chooseVideo),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary.withValues(alpha: .06),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _pick(context),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: .14)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      allowVideo || video
                          ? 'Take or add media'
                          : 'Take or add image',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                  ),
                ],
              ),
              if (paths.isNotEmpty) ...[
                const SizedBox(height: 12),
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
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _MediaPickAction {
  takePhoto(ImageSource.camera, false),
  choosePhoto(ImageSource.gallery, false),
  recordVideo(ImageSource.camera, true),
  chooseVideo(ImageSource.gallery, true);

  const _MediaPickAction(this.source, this.isVideo);

  final ImageSource source;
  final bool isVideo;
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
