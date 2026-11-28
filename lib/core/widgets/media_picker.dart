import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/theme.dart';
import '../utils/file_comparison.dart';
import 'app_toast.dart';

class MediaPicker extends StatefulWidget {
  const MediaPicker({
    super.key,
    required this.paths,
    required this.onChanged,
    this.video = false,
    this.allowVideo = false,
    this.maxMb = 4,
    this.maxFiles,
    this.showImagePreviews = false,
    this.gridPreviews = false,
  });

  final List<String> paths;
  final ValueChanged<List<String>> onChanged;
  final bool video;
  final bool allowVideo;
  final int maxMb;
  final int? maxFiles;
  final bool showImagePreviews;
  final bool gridPreviews;

  @override
  State<MediaPicker> createState() => _MediaPickerState();
}

class _MediaPickerState extends State<MediaPicker> {
  @override
  void initState() {
    super.initState();
    _recoverLostData();
  }

  Future<void> _recoverLostData() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final response = await ImagePicker().retrieveLostData();
      if (!mounted) return;
      if (response.file != null) {
        await _addPickedFile(response.file!);
      } else if (response.exception != null) {
        AppToast.error(context, 'Unable to recover the captured media.');
      }
    } catch (_) {
      // Lost-data recovery is Android-only and must not block the form.
    }
  }

  Future<void> _pick(BuildContext context, {int? replaceIndex}) async {
    if (replaceIndex == null &&
        widget.maxFiles != null &&
        widget.paths.length >= widget.maxFiles!) {
      AppToast.info(context, 'You can add up to ${widget.maxFiles} files.');
      return;
    }
    final picker = ImagePicker();
    final action = await _chooseMediaAction(context);
    if (action == null) return;
    XFile? file;
    try {
      file = action.isVideo
          ? await picker.pickVideo(source: action.source)
          : await picker.pickImage(
              source: action.source,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 75,
              requestFullMetadata: false,
            );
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
    await _addPickedFile(file, replaceIndex: replaceIndex);
  }

  Future<void> _addPickedFile(XFile file, {int? replaceIndex}) async {
    if (!mounted) return;
    final sizeMb = await file.length() / (1024 * 1024);
    if (sizeMb > widget.maxMb && mounted) {
      AppToast.error(
        context,
        'Each file must be ${widget.maxMb}MB or smaller.',
      );
      return;
    }
    for (var index = 0; index < widget.paths.length; index++) {
      if (index == replaceIndex) continue;
      final selectedPath = widget.paths[index];
      if (await filesHaveSameContent(file.path, selectedPath)) {
        if (mounted) AppToast.info(context, 'This file is already selected.');
        return;
      }
    }
    final persistedPath = await _persistPickedFile(file);
    if (!mounted) return;
    if (replaceIndex == null) {
      widget.onChanged([...widget.paths, persistedPath]);
    } else {
      final updated = List<String>.from(widget.paths);
      updated[replaceIndex] = persistedPath;
      widget.onChanged(updated);
    }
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
                label: widget.video ? 'Record video' : 'Take photo',
                onTap: () => Navigator.pop(
                  context,
                  widget.video
                      ? _MediaPickAction.recordVideo
                      : _MediaPickAction.takePhoto,
                ),
              ),
              const SizedBox(height: 8),
              _MediaTypeTile(
                icon: Icons.photo_library_rounded,
                label: widget.video ? 'Choose video' : 'Choose photo',
                onTap: () => Navigator.pop(
                  context,
                  widget.video
                      ? _MediaPickAction.chooseVideo
                      : _MediaPickAction.choosePhoto,
                ),
              ),
              if (widget.allowVideo && !widget.video) ...[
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
                      widget.allowVideo || widget.video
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
              if (widget.paths.isNotEmpty && widget.showImagePreviews) ...[
                const SizedBox(height: 12),
                if (widget.gridPreviews)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: widget.paths.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: .92,
                        ),
                    itemBuilder: (context, index) => _SelectedMediaGridPreview(
                      path: widget.paths[index],
                      onRemove: () => widget.onChanged(
                        widget.paths
                            .where((path) => path != widget.paths[index])
                            .toList(),
                      ),
                    ),
                  )
                else
                  for (var index = 0; index < widget.paths.length; index++) ...[
                    _SelectedMediaPreview(
                      path: widget.paths[index],
                      onReplace: () => _pick(context, replaceIndex: index),
                      onRemove: () => widget.onChanged(
                        widget.paths
                            .where((path) => path != widget.paths[index])
                            .toList(),
                      ),
                    ),
                    if (index < widget.paths.length - 1)
                      const SizedBox(height: 10),
                  ],
              ] else if (widget.paths.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final path in widget.paths)
                      Chip(
                        label: Text(
                          path.split('/').last,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onDeleted: () => widget.onChanged(
                          widget.paths.where((p) => p != path).toList(),
                        ),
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

class _SelectedMediaPreview extends StatelessWidget {
  const _SelectedMediaPreview({
    required this.path,
    required this.onReplace,
    required this.onRemove,
  });

  final String path;
  final VoidCallback onReplace;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isImage = _isImagePath(path);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              children: [
                AspectRatio(
                  aspectRatio: 1.65,
                  child: isImage
                      ? _ImagePreview(path: path)
                      : Container(
                          color: const Color(0xFFF1F3F6),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.insert_drive_file_outlined,
                            color: AppColors.muted,
                            size: 34,
                          ),
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Material(
                    color: Colors.white.withValues(alpha: .92),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Replace media',
                      onPressed: onReplace,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 7, 6, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    path.split('/').last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.text, fontSize: 13),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove media',
                  onPressed: onRemove,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: AppColors.muted,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectedMediaGridPreview extends StatelessWidget {
  const _SelectedMediaGridPreview({required this.path, required this.onRemove});

  final String path;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final isImage = _isImagePath(path);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  isImage
                      ? _ImagePreview(path: path)
                      : Container(
                          color: const Color(0xFFF1F3F6),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.play_circle_outline_rounded,
                            color: AppColors.muted,
                            size: 38,
                          ),
                        ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.white.withValues(alpha: .94),
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Remove media',
                        onPressed: onRemove,
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 7, 6, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    path.split('/').last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.text, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(path);
    final isRemote =
        uri != null && (uri.scheme == 'http' || uri.scheme == 'https');
    return isRemote
        ? Image.network(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const _BrokenMediaPreview(),
          )
        : Image.file(
            File(path),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const _BrokenMediaPreview(),
          );
  }
}

class _BrokenMediaPreview extends StatelessWidget {
  const _BrokenMediaPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF1F3F6),
      alignment: Alignment.center,
      child: const Icon(
        Icons.broken_image_outlined,
        color: AppColors.muted,
        size: 34,
      ),
    );
  }
}

bool _isImagePath(String path) {
  final extension = path.split('?').first.split('.').last.toLowerCase();
  return const {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'heic',
    'heif',
  }.contains(extension);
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
