import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../../app/theme.dart';
import '../../../core/widgets/app_toast.dart';

class ElectionUpdateEvidencePicker extends StatefulWidget {
  const ElectionUpdateEvidencePicker({
    super.key,
    required this.path,
    required this.onChanged,
  });

  final String? path;
  final ValueChanged<String?> onChanged;

  @override
  State<ElectionUpdateEvidencePicker> createState() =>
      _ElectionUpdateEvidencePickerState();
}

class _ElectionUpdateEvidencePickerState
    extends State<ElectionUpdateEvidencePicker> {
  @override
  void initState() {
    super.initState();
    _recoverLostData();
  }

  Future<void> _recoverLostData() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final response = await ImagePicker().retrieveLostData();
      if (!mounted || widget.path != null) return;
      if (response.file != null) {
        await _savePickedFile(response.file!);
      } else if (response.exception != null) {
        AppToast.error(context, 'Unable to recover the captured evidence.');
      }
    } catch (_) {
      // Lost-data recovery is Android-only and must not block the form.
    }
  }

  Future<void> _pick(BuildContext context) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 24.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
              SizedBox(height: 18.h),
              _EvidenceAction(
                icon: Icons.camera_alt_outlined,
                label: 'Take photo',
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              SizedBox(height: 8.h),
              _EvidenceAction(
                icon: Icons.photo_library_outlined,
                label: 'Choose from library',
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;

    try {
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 75,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      await _savePickedFile(picked);
    } catch (_) {
      if (context.mounted) AppToast.error(context, 'Unable to add evidence.');
    }
  }

  Future<void> _savePickedFile(XFile picked) async {
    if (!mounted) return;
    if (await picked.length() > 5 * 1024 * 1024) {
      if (mounted) AppToast.error(context, 'Evidence must be 5MB or smaller.');
      return;
    }
    final documents = await getApplicationDocumentsDirectory();
    final uploads = Directory('${documents.path}/media_uploads');
    if (!await uploads.exists()) await uploads.create(recursive: true);
    final extension = picked.name.contains('.')
        ? '.${picked.name.split('.').last}'
        : '.jpg';
    final target =
        '${uploads.path}/election_update_${DateTime.now().microsecondsSinceEpoch}$extension';
    final saved = await File(picked.path).copy(target);
    if (mounted) widget.onChanged(saved.path);
  }

  @override
  Widget build(BuildContext context) {
    final fileName = widget.path?.split('/').last;
    return Container(
      padding: EdgeInsets.fromLTRB(10.w, 9.h, 10.w, 9.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Row(
        children: [
          Container(
            width: 36.r,
            height: 36.r,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F3F6),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              widget.path == null
                  ? Icons.note_add_outlined
                  : Icons.check_rounded,
              color: widget.path == null ? AppColors.muted : AppColors.success,
              size: 19.sp,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.path == null ? 'Upload Evidence' : 'Evidence attached',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  fileName ?? '5MB max  •  JPG or PNG',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.muted, fontSize: 11.sp),
                ),
              ],
            ),
          ),
          if (widget.path != null)
            IconButton(
              tooltip: 'Remove evidence',
              onPressed: () => widget.onChanged(null),
              icon: Icon(Icons.close_rounded, size: 18.sp),
            )
          else
            OutlinedButton(
              onPressed: () => _pick(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                minimumSize: Size(72.w, 38.h),
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
              child: Text('Upload', style: TextStyle(fontSize: 13.sp)),
            ),
        ],
      ),
    );
  }
}

class _EvidenceAction extends StatelessWidget {
  const _EvidenceAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
    );
  }
}
