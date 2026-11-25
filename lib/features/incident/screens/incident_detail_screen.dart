import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:video_player/video_player.dart';

import '../../../app/theme.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/empty_state.dart';
import '../models/incident_submission.dart';

class IncidentDetailScreen extends StatelessWidget {
  const IncidentDetailScreen({super.key, required this.submission});

  final IncidentSubmission? submission;

  @override
  Widget build(BuildContext context) {
    final item = submission;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: item == null
            ? const Center(
                child: EmptyState(
                  icon: Icons.report_rounded,
                  title: 'Report details unavailable',
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(48.w, 18.h, 48.w, 0),
                    child: _IncidentDetailHeader(
                      onBack: () => Navigator.of(context).pop(),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(24.w, 68.h, 24.w, 28.h),
                      children: [
                        _IncidentCycleCard(
                          cycle: item.electionCycle.isEmpty
                              ? 'Election cycle unavailable'
                              : item.electionCycle,
                        ),
                        SizedBox(height: 32.h),
                        _IncidentInfoCard(item: item),
                        SizedBox(height: 18.h),
                        _IncidentDescriptionCard(description: item.description),
                        if (item.mediaUrls.isNotEmpty) ...[
                          SizedBox(height: 18.h),
                          _IncidentSupportingDocuments(media: item.mediaUrls),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _IncidentDetailHeader extends StatelessWidget {
  const _IncidentDetailHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(16.r),
            child: Container(
              width: 82.w,
              height: 82.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: const Color(0xFFE5E7EB)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D0F172A),
                    blurRadius: 12,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(Icons.chevron_left_rounded, size: 36.sp),
            ),
          ),
        ),
        Expanded(
          child: Text(
            'Report details',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 26.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(width: 82.w),
      ],
    );
  }
}

class _IncidentCycleCard extends StatelessWidget {
  const _IncidentCycleCard({required this.cycle});

  final String cycle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 17.h, 14.w, 18.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFB9E5F8), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x102BA7DB), blurRadius: 3, spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Election cycle',
            style: TextStyle(color: AppColors.muted, fontSize: 16.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            cycle,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _IncidentInfoCard extends StatelessWidget {
  const _IncidentInfoCard({required this.item});

  final IncidentSubmission item;

  @override
  Widget build(BuildContext context) {
    final type = item.incidentTypeLabel.trim().isNotEmpty
        ? item.incidentTypeLabel
        : item.category;
    return _IncidentDetailCard(
      title: 'Incident Information',
      children: [
        _IncidentInfoRow(
          label: 'Incident type',
          value: _titleCase(type.isEmpty ? 'Incident' : type),
        ),
        _IncidentInfoRow(
          label: item.locationLevel.isEmpty ? 'Location' : item.locationLevel,
          value: item.locationName.isEmpty ? '-' : item.locationName,
        ),
        _IncidentInfoRow(
          label: 'Time',
          value: item.incidenceTime.isEmpty
              ? '-'
              : _incidentTime(item.incidenceTime),
        ),
      ],
    );
  }
}

class _IncidentDescriptionCard extends StatelessWidget {
  const _IncidentDescriptionCard({required this.description});

  final String description;

  @override
  Widget build(BuildContext context) {
    return _IncidentDetailCard(
      title: 'Incident Description',
      children: [
        Text(
          description.trim().isEmpty
              ? 'No description provided.'
              : description.trim(),
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 16.sp,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _IncidentSupportingDocuments extends StatelessWidget {
  const _IncidentSupportingDocuments({required this.media});

  final List<String> media;

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 48.w - 12.w) / 2;
    return _IncidentDetailCard(
      title: 'Supporting document',
      children: [
        Wrap(
          spacing: 12.w,
          runSpacing: 12.h,
          children: [
            for (final url in media)
              SizedBox(
                width: width,
                child: _RemoteMedia(url: url, showFileName: true),
              ),
          ],
        ),
      ],
    );
  }
}

class _IncidentDetailCard extends StatelessWidget {
  const _IncidentDetailCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(14.w, 18.h, 14.w, 18.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE1E5EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.primaryDark,
              fontSize: 19.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 20.h),
          ...children,
        ],
      ),
    );
  }
}

class _IncidentInfoRow extends StatelessWidget {
  const _IncidentInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 22.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: AppColors.muted, fontSize: 17.sp),
            ),
          ),
          SizedBox(width: 12.w),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 17.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoteMedia extends StatelessWidget {
  const _RemoteMedia({required this.url, this.showFileName = false});

  final String url;
  final bool showFileName;

  bool get _isVideo {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return const ['.mp4', '.mov', '.m4v', '.webm'].any(path.endsWith);
  }

  bool get _isAudio {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return const [
      '.m4a',
      '.mp3',
      '.aac',
      '.wav',
      '.ogg',
      '.flac',
    ].any(path.endsWith);
  }

  Future<void> _showPreview(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialogContext).height * .78,
                minWidth: double.infinity,
              ),
              child: _isAudio
                  ? _RemoteAudio(url: url)
                  : _isVideo
                  ? _RemoteVideo(url: url)
                  : InteractiveViewer(
                      minScale: 1,
                      maxScale: 5,
                      child: Image.network(
                        url,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) =>
                            const _MediaError(message: 'Unable to load image'),
                      ),
                    ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton.filled(
                tooltip: 'Close preview',
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _isAudio ? 'Open voice note' : 'Open media preview',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showPreview(context),
        child: Container(
          width: showFileName ? double.infinity : 108,
          padding: showFileName ? const EdgeInsets.all(4) : EdgeInsets.zero,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: double.infinity,
                  height: showFileName ? 128 : 108,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_isAudio)
                        const _AudioThumbnail()
                      else if (_isVideo)
                        _RemoteVideoThumbnail(url: url)
                      else
                        Image.network(
                          url,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) =>
                              progress == null
                              ? child
                              : const Center(
                                  child: CircularProgressIndicator(),
                                ),
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image_outlined,
                            color: AppColors.muted,
                          ),
                        ),
                      const Positioned(
                        right: 6,
                        bottom: 6,
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black54,
                          child: Icon(
                            Icons.open_in_full_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showFileName)
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 7, 6, 5),
                  child: Text(
                    _mediaFileName(url),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: AppColors.text, fontSize: 13.sp),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AudioThumbnail extends StatelessWidget {
  const _AudioThumbnail();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.background,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.graphic_eq_rounded, color: AppColors.primary, size: 36),
          SizedBox(height: 6),
          Text('Voice note', style: TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _RemoteVideoThumbnail extends StatefulWidget {
  const _RemoteVideoThumbnail({required this.url});

  final String url;

  @override
  State<_RemoteVideoThumbnail> createState() => _RemoteVideoThumbnailState();
}

class _RemoteVideoThumbnailState extends State<_RemoteVideoThumbnail> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialize;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _initialize = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialize,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError ||
            _controller.value.size.width <= 0 ||
            _controller.value.size.height <= 0) {
          return const _AudioThumbnail();
        }
        return Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller.value.size.width,
                height: _controller.value.size.height,
                child: VideoPlayer(_controller),
              ),
            ),
            const Icon(
              Icons.play_circle_fill_rounded,
              color: Colors.white,
              size: 38,
              shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
            ),
          ],
        );
      },
    );
  }
}

class _RemoteVideo extends StatefulWidget {
  const _RemoteVideo({required this.url});

  final String url;

  @override
  State<_RemoteVideo> createState() => _RemoteVideoState();
}

class _RemoteVideoState extends State<_RemoteVideo> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialize;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _initialize = _controller.initialize();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayback() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
      } else {
        _controller.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialize,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _RemoteAudio(url: widget.url);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const AspectRatio(
            aspectRatio: 16 / 9,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final videoSize = _controller.value.size;
        if (videoSize.width <= 0 || videoSize.height <= 0) {
          return _RemoteAudio(url: widget.url);
        }
        final aspectRatio = _controller.value.aspectRatio > 0
            ? _controller.value.aspectRatio
            : 16 / 9;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: _togglePlayback,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                  if (!_controller.value.isPlaying)
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.black54,
                      child: Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                ],
              ),
            ),
            VideoProgressIndicator(
              _controller,
              allowScrubbing: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ],
        );
      },
    );
  }
}

class _RemoteAudio extends StatefulWidget {
  const _RemoteAudio({required this.url});

  final String url;

  @override
  State<_RemoteAudio> createState() => _RemoteAudioState();
}

class _RemoteAudioState extends State<_RemoteAudio> {
  late final AudioPlayer _player;
  late final Future<Duration?> _initialize;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    _initialize = _player.setUrl(widget.url);
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle(PlayerState state) async {
    if (state.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
      await _player.play();
    } else if (state.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Duration?>(
      future: _initialize,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _MediaError(message: 'Unable to load voice note');
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 112,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final duration = snapshot.data ?? Duration.zero;
        return Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, stateSnapshot) {
                  final state = stateSnapshot.data ?? _player.playerState;
                  final buffering =
                      state.processingState == ProcessingState.loading ||
                      state.processingState == ProcessingState.buffering;
                  return IconButton.filled(
                    tooltip: state.playing
                        ? 'Pause voice note'
                        : 'Play voice note',
                    onPressed: buffering ? null : () => _toggle(state),
                    icon: buffering
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            state.playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Voice note',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    StreamBuilder<Duration>(
                      stream: _player.positionStream,
                      builder: (context, positionSnapshot) {
                        final position = positionSnapshot.data ?? Duration.zero;
                        final maxMs = duration.inMilliseconds.toDouble();
                        final valueMs = position.inMilliseconds
                            .clamp(0, duration.inMilliseconds)
                            .toDouble();
                        return Slider(
                          value: maxMs == 0 ? 0 : valueMs,
                          max: maxMs == 0 ? 1 : maxMs,
                          onChanged: maxMs == 0
                              ? null
                              : (value) => _player.seek(
                                  Duration(milliseconds: value.round()),
                                ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MediaError extends StatelessWidget {
  const _MediaError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.broken_image_outlined, color: AppColors.muted),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

String _incidentTime(String value) {
  return formatTimeString(value);
}

String _mediaFileName(String path) {
  final uri = Uri.tryParse(path);
  final name = uri?.pathSegments.lastOrNull ?? path.split('/').last;
  return name.isEmpty ? 'media' : name;
}

String _titleCase(String value) {
  return value
      .trim()
      .split(RegExp(r'\s+|_+'))
      .where((word) => word.isNotEmpty)
      .map((word) {
        if (word.length == 1) return word.toUpperCase();
        return '${word[0].toUpperCase()}${word.substring(1)}';
      })
      .join(' ');
}
