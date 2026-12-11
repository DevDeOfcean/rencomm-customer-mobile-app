import 'dart:io';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

bool isRepairVideoMedia(String source) {
  final path = Uri.tryParse(source)?.path.toLowerCase() ?? source.toLowerCase();
  return const {
    '.avi',
    '.m4v',
    '.mkv',
    '.mov',
    '.mp4',
    '.mpeg',
    '.mpg',
    '.webm',
  }.any(path.endsWith);
}

class RepairMediaThumbnail extends StatelessWidget {
  final String source;
  final bool isLocalFile;

  const RepairMediaThumbnail({
    super.key,
    required this.source,
    this.isLocalFile = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isRepairVideoMedia(source)) {
      return Container(
        color: const Color(0xFF1F2937),
        child: const Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.videocam_outlined, color: Colors.white54, size: 38),
            Icon(Icons.play_circle_fill, color: Colors.white, size: 28),
          ],
        ),
      );
    }

    return isLocalFile
        ? Image.file(
            File(source),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _brokenMedia(),
          )
        : Image.network(
            source,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _brokenMedia(),
          );
  }

  Widget _brokenMedia() => Container(
        color: Colors.grey.shade200,
        child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
      );
}

class RepairVideoPlayer extends StatefulWidget {
  final String source;
  final BoxFit fit;

  const RepairVideoPlayer({
    super.key,
    required this.source,
    this.fit = BoxFit.contain,
  });

  @override
  State<RepairVideoPlayer> createState() => _RepairVideoPlayerState();
}

class _RepairVideoPlayerState extends State<RepairVideoPlayer> {
  late final VideoPlayerController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.source));
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(false);
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Unable to play this video: $error');
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            _errorMessage!,
            style: const TextStyle(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (!_controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    final videoWidth = _controller.value.size.width;
    final videoHeight = _controller.value.size.height;
    final aspectRatio = _controller.value.aspectRatio > 0
        ? _controller.value.aspectRatio
        : 16 / 9;
    return ClipRect(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final video = widget.fit == BoxFit.cover
              ? FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: videoWidth,
                    height: videoHeight,
                    child: VideoPlayer(_controller),
                  ),
                )
              : Center(
                  child: AspectRatio(
                    aspectRatio: aspectRatio,
                    child: VideoPlayer(_controller),
                  ),
                );

          return Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              video,
              ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: _controller,
                builder: (context, value, child) => IconButton(
                  onPressed: () => value.isPlaying
                      ? _controller.pause()
                      : _controller.play(),
                  icon: Icon(
                    value.isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                    color: Colors.white,
                    size: 56,
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 4,
                child: VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: Colors.blue,
                    bufferedColor: Colors.white54,
                    backgroundColor: Colors.white24,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
