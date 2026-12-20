import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../../../ui/core/widgets/kkanyang_lines.dart';
import '../../../../ui/core/widgets/mascot.dart';

enum CompletionTier { quiet, routine, record }

class CompletionHero extends StatefulWidget {
  const CompletionHero({super.key, required this.tier, this.gems});

  final CompletionTier tier;
  final int? gems;

  @override
  State<CompletionHero> createState() => _CompletionHeroState();
}

class _Piece {
  _Piece(math.Random r)
    : x = r.nextDouble(),
      delay = r.nextDouble() * .22,
      speed = .55 + r.nextDouble() * .3,
      size = 6 + r.nextDouble() * 6,
      phase = r.nextDouble() * 6,
      spin = 2 + r.nextDouble() * 6,
      color = _palette[r.nextInt(_palette.length)];

  final double x, delay, speed, size, phase, spin;
  final Color color;

  static const _palette = [
    Color(0xFF4361EE),
    Color(0xFFE8590C),
    Color(0xFFFFC53D),
    Color(0xFF3DBE6B),
    Color(0xFF9B5DE5),
  ];
}

class _CompletionHeroState extends State<CompletionHero>
    with SingleTickerProviderStateMixin {
  static const _height = 304.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final List<_Piece> _pieces = _makePieces();
  late final KkanyangLine _line = KkanyangLines.next(switch (widget.tier) {
    CompletionTier.quiet => 'doneQuiet',
    CompletionTier.routine => 'doneRoutine',
    CompletionTier.record => 'doneRecord',
  });
  bool _started = false;
  VideoPlayerController? _sound;

  Future<void> _playSound() async {
    try {
      final sound = VideoPlayerController.asset(
        'assets/sounds/workout_complete.wav',
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );
      _sound = sound;
      await sound.initialize();
      if (mounted) await sound.play();
    } catch (_) {}
  }

  List<_Piece> _makePieces() {
    if (widget.tier != CompletionTier.record) return const [];
    final random = math.Random(11);
    return List.generate(46, (_) => _Piece(random));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _playSound();
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
      return;
    }
    _controller.forward();
    if (widget.tier == CompletionTier.record) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _sound?.dispose().ignore();
    super.dispose();
  }

  bool _isCompact(BuildContext context) {
    final media = MediaQuery.of(context);
    return media.size.height < 700 || media.textScaler.scale(10) > 11.5;
  }

  @override
  Widget build(BuildContext context) {
    final gems = widget.gems ?? 0;
    if (_isCompact(context)) return _compact(gems);
    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final p = _controller.value;
            final catScale = Curves.easeOutBack.transform(
              (p / .22).clamp(0.0, 1.0),
            );
            final bubble = Curves.easeOut.transform(
              ((p - .18) / .14).clamp(0.0, 1.0),
            );
            return Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _EffectPainter(
                      progress: p,
                      tier: widget.tier,
                      pieces: _pieces,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Opacity(
                      opacity: bubble,
                      child: Transform.scale(
                        scale: .88 + .12 * bubble,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 270),
                          child: KkanyangBubble(
                            text: _line.text,
                            kind: _line.kind,
                            tail: TailSide.bottom,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 98,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Transform.scale(
                      scale: catScale,
                      alignment: Alignment.bottomCenter,
                      child: Kkanyang(_line.pose, height: 140),
                    ),
                  ),
                ),
                if (gems > 0)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _GemCounter(progress: p, gems: gems),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

extension on _CompletionHeroState {
  Widget _compact(int gems) {
    return SizedBox(
      height: 104,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final p = _controller.value;
          final catScale = Curves.easeOutBack.transform(
            (p / .22).clamp(0.0, 1.0),
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _EffectPainter(
                    progress: p,
                    tier: widget.tier,
                    pieces: _pieces,
                    center: const Offset(52, 52),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: Transform.scale(
                  scale: catScale,
                  child: Kkanyang(_line.pose, height: 100),
                ),
              ),
              if (gems > 0)
                Positioned(
                  left: 120,
                  right: 0,
                  top: 24,
                  child: _GemCounter(progress: p, gems: gems),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GemCounter extends StatelessWidget {
  const _GemCounter({required this.progress, required this.gems});

  final double progress;
  final int gems;

  @override
  Widget build(BuildContext context) {
    final fill = ((progress - .3) / .26).clamp(0.0, 1.0);
    final bumpT = ((progress - .56) / .12).clamp(0.0, 1.0);
    final scale = 1 + .08 * math.sin(math.pi * bumpT);
    return Opacity(
      opacity: ((progress - .22) / .1).clamp(0.0, 1.0),
      child: Transform.scale(
        scale: scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: const Color(0xFFEDF1FF),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const ItemImage(ItemIcon.coin, size: 24),
              const SizedBox(width: 10),
              const Text('이번에 받은 무빗', style: TextStyle(fontSize: 13)),
              const Spacer(),
              Text(
                '+${(gems * fill).round()}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF4361EE),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EffectPainter extends CustomPainter {
  _EffectPainter({
    required this.progress,
    required this.tier,
    required this.pieces,
    this.center,
  });

  final double progress;
  final CompletionTier tier;
  final List<_Piece> pieces;
  final Offset? center;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = center ?? Offset(size.width / 2, 98 + 84);
    if (tier != CompletionTier.quiet) _rings(canvas, origin);
    if (tier != CompletionTier.quiet) _coins(canvas, size, origin);
    if (tier == CompletionTier.record) _confetti(canvas, size);
    _sparkles(canvas, size);
  }

  void _rings(Canvas canvas, Offset center) {
    for (var k = 0; k < 2; k++) {
      final t = ((progress - .1 - k * .1) / .3).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF4361EE).withValues(alpha: .45 * (1 - t));
      canvas.drawCircle(center, 30 + 150 * Curves.easeOut.transform(t), paint);
    }
  }

  void _coins(Canvas canvas, Size size, Offset from) {
    final to = center == null
        ? Offset(size.width / 2 - 70, size.height - 28)
        : Offset(size.width * .6, size.height / 2);
    for (var i = 0; i < 8; i++) {
      final t = ((progress - .24 - i * .02) / .26).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final spread = (i - 3.5) * 14;
      final e = Curves.easeIn.transform(t);
      final pos = Offset(
        from.dx + (to.dx - from.dx) * e + spread * math.sin(math.pi * t),
        from.dy + (to.dy - from.dy) * e - 40 * math.sin(math.pi * t),
      );
      final alpha = t < .15 ? t / .15 : (t > .85 ? (1 - t) / .15 : 1.0);
      _diamond(
        canvas,
        pos,
        8,
        const Color(0xFF4361EE).withValues(alpha: alpha),
      );
    }
  }

  void _diamond(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _confetti(Canvas canvas, Size size) {
    for (final piece in pieces) {
      final t = ((progress - .04 - piece.delay) / piece.speed).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final x = piece.x * size.width + math.sin(t * 6 + piece.phase) * 14;
      final y = -20 + t * (size.height + 40);
      final alpha = t > .85 ? (1 - t) / .15 : 1.0;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * piece.spin);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: piece.size,
            height: piece.size * 1.6,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = piece.color.withValues(alpha: alpha),
      );
      canvas.restore();
    }
  }

  void _sparkles(Canvas canvas, Size size) {
    const spots = [
      Offset(.18, .34),
      Offset(.80, .30),
      Offset(.86, .56),
      Offset(.12, .60),
    ];
    for (var i = 0; i < spots.length; i++) {
      final t = ((progress - .2 - i * .07) / .22).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final scale = math.sin(math.pi * t);
      final c = Offset(spots[i].dx * size.width, spots[i].dy * size.height);
      final r = 9 * scale;
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx + r * .3, c.dy - r * .3)
        ..lineTo(c.dx + r, c.dy)
        ..lineTo(c.dx + r * .3, c.dy + r * .3)
        ..lineTo(c.dx, c.dy + r)
        ..lineTo(c.dx - r * .3, c.dy + r * .3)
        ..lineTo(c.dx - r, c.dy)
        ..lineTo(c.dx - r * .3, c.dy - r * .3)
        ..close();
      canvas.drawPath(path, Paint()..color = const Color(0xFFFFC53D));
    }
  }

  @override
  bool shouldRepaint(_EffectPainter old) =>
      old.progress != progress || old.tier != tier;
}
