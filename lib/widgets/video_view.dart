import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/media_item.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

class PreviewError extends StatelessWidget {
  const PreviewError({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.broken_image_outlined, color: Colors.white70, size: 40),
          const SizedBox(height: 12),
          Text(
            'This file cannot be shown. It may have expired or be damaged.',
            textAlign: TextAlign.center,
            style: AppTheme.text(15, 400, color: Colors.white70),
          ),
        ],
      ),
    ),
  );
}

/// Plays a local video. Only the [active] page plays; leaving the app pauses it.
class VideoView extends StatefulWidget {
  const VideoView({super.key, required this.item, required this.active});
  final MediaItem item;
  final bool active;

  @override
  State<VideoView> createState() => _VideoViewState();
}

class _VideoViewState extends State<VideoView> {
  late final _player = VideoPlayerController.contentUri(Uri.parse(widget.item.uri));
  late final AppLifecycleListener _lifecycle;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _player.pause);
    _open();
  }

  Future<void> _open() async {
    try {
      await _player.initialize();
      if (!mounted) return;
      if (widget.active) await _player.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(VideoView old) {
    super.didUpdateWidget(old);
    if (old.active == widget.active || !_player.value.isInitialized) return;
    widget.active ? _player.play() : _player.pause();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final value = _player.value;
    if (value.isPlaying) return _player.pause();
    if (value.position >= value.duration) await _player.seekTo(Duration.zero);
    await _player.play();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const PreviewError();
    return ValueListenableBuilder(
      valueListenable: _player,
      builder: (context, value, _) {
        if (value.hasError) return const PreviewError();
        if (!value.isInitialized) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        return Column(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: value.isPlaying ? 'Pause video' : 'Play video',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggle,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Center(
                        child: AspectRatio(aspectRatio: value.aspectRatio, child: VideoPlayer(_player)),
                      ),
                      AnimatedOpacity(
                        opacity: value.isPlaying ? 0 : 1,
                        duration: const Duration(milliseconds: 160),
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                          child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 44),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.gutter),
              child: Row(
                children: [
                  Text(formatDuration(value.position), style: AppTheme.text(13, 500, color: Colors.white)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: VideoProgressIndicator(
                        _player,
                        allowScrubbing: true,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        colors: const VideoProgressColors(
                          playedColor: Colors.white,
                          bufferedColor: Colors.white30,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ),
                  ),
                  Text(formatDuration(value.duration), style: AppTheme.text(13, 500, color: Colors.white70)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
