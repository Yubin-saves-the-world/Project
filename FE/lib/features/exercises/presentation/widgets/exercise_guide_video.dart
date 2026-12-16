import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../../ui/core/widgets/design_reference_page.dart';
import '../../../body_analysis/presentation/pages/analysis_run_page.dart'
    show AnalysisPanel;

const _guideVideos = {'바벨벤치프레스': 'assets/videos/barbell_bench_press.mp4'};

String? exerciseGuideVideo(String name) =>
    _guideVideos[name.replaceAll(' ', '')];

class ExerciseGuideVideo extends StatefulWidget {
  const ExerciseGuideVideo({super.key, required this.asset});
  final String asset;

  @override
  State<ExerciseGuideVideo> createState() => _ExerciseGuideVideoState();
}

class _ExerciseGuideVideoState extends State<ExerciseGuideVideo> {
  late final VideoPlayerController _controller = VideoPlayerController.asset(
    widget.asset,
    videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
  );
  bool _ready = false, _failed = false, _muted = false;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(true);
      await _controller.setVolume(1);
      if (!mounted) return;
      setState(() => _ready = true);
      await _controller.play();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() =>
      _controller.value.isPlaying ? _controller.pause() : _controller.play();

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    await _controller.setVolume(_muted ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) => AnalysisPanel(
    children: [
      Text(
        '시범 영상',
        style: ReferenceStyle.text(16, 24, weight: FontWeight.w500),
      ),
      const SizedBox(height: 12),
      if (_failed)
        Text(
          '영상을 재생하지 못했어요.',
          style: ReferenceStyle.text(14, 21, color: ReferenceStyle.muted),
        )
      else if (!_ready)
        const SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator()),
        )
      else
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: _controller.value.aspectRatio,
            child: ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: _controller,
              builder: (_, value, _) => Stack(
                fit: StackFit.expand,
                children: [
                  VideoPlayer(_controller),
                  Semantics(
                    button: true,
                    label: value.isPlaying ? '영상 멈춤' : '영상 재생',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _togglePlay,
                      child: value.isPlaying
                          ? const SizedBox.expand()
                          : const Center(
                              child: Icon(
                                Icons.play_circle_fill,
                                size: 64,
                                color: Colors.black54,
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      tooltip: _muted ? '소리 켜기' : '소리 끄기',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black45,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _toggleMute,
                      icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: VideoProgressIndicator(
                      _controller,
                      allowScrubbing: true,
                      colors: const VideoProgressColors(
                        playedColor: ReferenceStyle.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
