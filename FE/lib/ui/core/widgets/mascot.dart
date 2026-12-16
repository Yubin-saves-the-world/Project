import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'kkanyang_lines.dart';

const kkanyangFaceAsset = 'assets/mascot/kkanyang_face.png';

String kkanyangAsset(int pose) =>
    pose == 0 ? kkanyangFaceAsset : 'assets/mascot/kkanyang_${pose.toString().padLeft(2, '0')}.png';

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

String keepAll(String text) => text
    .split(' ')
    .map((word) => word.runes.map(String.fromCharCode).join('⁠'))
    .join(' ');

class Kkanyang extends StatelessWidget {
  const Kkanyang(this.pose, {super.key, this.height = 96});

  final int pose;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      kkanyangAsset(pose),
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

class KkanyangFace extends StatelessWidget {
  const KkanyangFace({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      kkanyangFaceAsset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

class KkanyangAvatar extends StatelessWidget {
  const KkanyangAvatar({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFEDF1FF),
      ),
      child: ClipOval(
        child: Image.asset(
          kkanyangFaceAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

class Breathe extends StatefulWidget {
  const Breathe({super.key, required this.child, this.distance = 4});

  final Widget child;
  final double distance;

  @override
  State<Breathe> createState() => _BreatheState();
}

class _BreatheState extends State<Breathe> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true, count: 4);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (_, child) => Transform.translate(
        offset: Offset(
          0,
          -widget.distance * Curves.easeInOut.transform(_controller.value),
        ),
        child: child,
      ),
    );
  }
}

class _BubbleStyle {
  const _BubbleStyle({
    required this.background,
    required this.border,
    this.textColor = const Color(0xFF1C1C1C),
    this.weight = FontWeight.w500,
    this.size = 13.5,
    this.shadow = true,
  });

  final Color background;
  final Color border;
  final Color textColor;
  final FontWeight weight;
  final double size;
  final bool shadow;
}

_BubbleStyle _styleOf(BubbleKind kind) => switch (kind) {
  BubbleKind.say => const _BubbleStyle(
    background: Colors.white,
    border: Color(0xFFD9DEEE),
  ),
  BubbleKind.shout => const _BubbleStyle(
    background: Color(0xFFFFF4EC),
    border: Color(0xFFF2B38A),
    weight: FontWeight.w700,
  ),
  BubbleKind.think => const _BubbleStyle(
    background: Color(0xFFF7F8FC),
    border: Color(0xFFE2E6F2),
  ),
  BubbleKind.whisper => const _BubbleStyle(
    background: Color(0xFFF4F6FB),
    border: Color(0xFFE2E6F2),
    textColor: Color(0xFF5B6280),
    size: 12.5,
    shadow: false,
  ),
  BubbleKind.calm => const _BubbleStyle(
    background: Color(0xFFEEF4FF),
    border: Color(0xFFBFD0F5),
    shadow: false,
  ),
};

enum TailSide { left, bottom }

class KkanyangBubble extends StatelessWidget {
  const KkanyangBubble({
    super.key,
    required this.text,
    this.kind = BubbleKind.say,
    this.tail = TailSide.left,
    this.tailTop = 22,
  });

  final String text;
  final BubbleKind kind;
  final TailSide tail;
  final double tailTop;

  List<InlineSpan> _spans() {
    final spans = <InlineSpan>[];
    var last = 0;
    for (final match in RegExp(r'\d+').allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: keepAll(text.substring(last, match.start))));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: const TextStyle(
            color: Color(0xFF4361EE),
            fontWeight: FontWeight.w800,
          ),
        ),
      );
      last = match.end;
    }
    if (last < text.length) spans.add(TextSpan(text: keepAll(text.substring(last))));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final style = _styleOf(kind);
    final radius = kind == BubbleKind.shout
        ? const BorderRadius.only(
            topLeft: Radius.circular(14),
            topRight: Radius.circular(22),
            bottomLeft: Radius.circular(14),
            bottomRight: Radius.circular(22),
          )
        : BorderRadius.circular(18);
    final side = BorderSide(color: style.border, width: 1.5);
    final body = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: radius,
        border: Border.all(color: style.border, width: 1.5),
        boxShadow: style.shadow
            ? const [
                BoxShadow(
                  color: Color(0x1A283264),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Text.rich(
        TextSpan(
          children: _spans(),
          style: TextStyle(
            fontSize: style.size,
            height: 1.5,
            fontWeight: style.weight,
            color: style.textColor,
          ),
        ),
      ),
    );
    final Widget decoration;
    if (kind == BubbleKind.think) {
      decoration = Positioned(
        left: -16,
        top: tailTop + 12,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: style.background,
                border: Border.all(color: style.border, width: 1.5),
              ),
            ),
            Positioned(
              left: -8,
              top: 8,
              child: Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: style.background,
                  border: Border.all(color: style.border, width: 1.2),
                ),
              ),
            ),
          ],
        ),
      );
    } else if (tail == TailSide.bottom) {
      decoration = Positioned(
        bottom: -7,
        left: 0,
        right: 0,
        child: Center(
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 13,
              height: 13,
              decoration: BoxDecoration(
                color: style.background,
                border: Border(right: side, bottom: side),
                borderRadius: const BorderRadius.only(bottomRight: Radius.circular(3)),
              ),
            ),
          ),
        ),
      );
    } else {
      decoration = Positioned(
        left: -7,
        top: tailTop,
        child: Transform.rotate(
          angle: math.pi / 4,
          child: Container(
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              color: style.background,
              border: Border(left: side, bottom: side),
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(3)),
            ),
          ),
        ),
      );
    }
    return Stack(clipBehavior: Clip.none, children: [body, decoration]);
  }
}

class _Entrance extends StatefulWidget {
  const _Entrance({super.key, required this.builder});

  final Widget Function(Animation<double> cat, Animation<double> bubble) builder;

  @override
  State<_Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<_Entrance> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0 && !_controller.isAnimating) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cat = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .6, curve: Curves.easeOutBack),
    );
    final bubble = CurvedAnimation(
      parent: _controller,
      curve: const Interval(.4, 1, curve: Curves.easeOut),
    );
    return widget.builder(cat, bubble);
  }
}

class KkanyangSays extends StatelessWidget {
  const KkanyangSays({super.key, required this.line, this.height = 112});

  final KkanyangLine line;
  final double height;

  @override
  Widget build(BuildContext context) {
    return _Entrance(
      key: ValueKey('${line.pose}:${line.text}'),
      builder: (cat, bubble) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScaleTransition(
            scale: cat,
            alignment: Alignment.bottomCenter,
            child: Breathe(child: Kkanyang(line.pose, height: height)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: FadeTransition(
                opacity: bubble,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .88, end: 1).animate(bubble),
                  alignment: Alignment.topLeft,
                  child: KkanyangBubble(text: line.text, kind: line.kind),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class KkanyangSaysTop extends StatelessWidget {
  const KkanyangSaysTop({super.key, required this.line, this.height = 150});

  final KkanyangLine line;
  final double height;

  @override
  Widget build(BuildContext context) {
    return _Entrance(
      key: ValueKey('${line.pose}:${line.text}'),
      builder: (cat, bubble) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FadeTransition(
            opacity: bubble,
            child: ScaleTransition(
              scale: Tween<double>(begin: .88, end: 1).animate(bubble),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: KkanyangBubble(
                  text: line.text,
                  kind: line.kind,
                  tail: TailSide.bottom,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ScaleTransition(
            scale: cat,
            alignment: Alignment.bottomCenter,
            child: Breathe(child: Kkanyang(line.pose, height: height)),
          ),
        ],
      ),
    );
  }
}

class StampBadge extends StatelessWidget {
  const StampBadge({
    super.key,
    required this.text,
    this.color = const Color(0xFFE8590C),
    this.animate = true,
    this.fontSize = 16,
  });

  final String text;
  final Color color;
  final bool animate;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 2.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
        ),
      ),
    );
    if (!animate || _reduceMotion(context)) {
      return Transform.rotate(angle: -.24, child: badge);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: math.min(1, t * 3),
        child: Transform.rotate(
          angle: -.24,
          child: Transform.scale(scale: 2.4 - 1.4 * t, child: child),
        ),
      ),
      child: badge,
    );
  }
}

class _GemBurst extends StatelessWidget {
  const _GemBurst({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (_, _) {
        final gems = <Widget>[];
        for (var i = 0; i < 10; i++) {
          final start = i * .04;
          final t = ((progress.value - start) / .7).clamp(0.0, 1.0);
          final angle = (-70 + i * 15.5) * math.pi / 180;
          final distance = 90 + (i % 3) * 26;
          final dx = math.sin(angle) * distance * Curves.easeOut.transform(t);
          final dy = -math.cos(angle).abs() * 40 * Curves.easeOut.transform(t) +
              130 * t * t;
          gems.add(
            Positioned.fill(
              child: Center(
                child: Opacity(
                  opacity: t == 0 ? 0 : (1 - t).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(dx, dy),
                    child: Transform.rotate(
                      angle: math.pi / 4,
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4361EE),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        return Stack(children: gems);
      },
    );
  }
}

class _Celebration extends StatefulWidget {
  const _Celebration({required this.line, required this.title, required this.stamp});

  final KkanyangLine line;
  final String title;
  final String stamp;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration> with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null) return;
    if (_reduceMotion(context)) {
      _burst.value = 1;
    } else {
      _burst.forward();
    }
    _timer = Timer(const Duration(milliseconds: 2100), () {
      if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 300,
          height: 400,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KkanyangBubble(
                      text: widget.line.text,
                      kind: widget.line.kind,
                      tail: TailSide.bottom,
                    ),
                    const SizedBox(height: 14),
                    Kkanyang(widget.line.pose, height: 160),
                    const SizedBox(height: 10),
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    StampBadge(text: widget.stamp),
                  ],
                ),
              ),
              Positioned.fill(child: IgnorePointer(child: _GemBurst(progress: _burst))),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showKkanyangCelebration(
  BuildContext context, {
  required KkanyangLine line,
  required String title,
  String stamp = '교환 완료',
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '닫기',
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, _, _) => _Celebration(line: line, title: title, stamp: stamp),
    transitionBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: .92, end: 1).animate(animation),
        child: child,
      ),
    ),
  );
}

class KkanyangStrip extends StatefulWidget {
  const KkanyangStrip({
    super.key,
    required this.pool,
    this.values = const {},
    this.height = 84,
  });

  final String pool;
  final Map<String, Object> values;
  final double height;

  @override
  State<KkanyangStrip> createState() => _KkanyangStripState();
}

class _KkanyangStripState extends State<KkanyangStrip> {
  late KkanyangLine _line = KkanyangLines.next(widget.pool, values: widget.values);

  @override
  void didUpdateWidget(KkanyangStrip old) {
    super.didUpdateWidget(old);
    if (old.pool != widget.pool) {
      _line = KkanyangLines.next(widget.pool, values: widget.values);
    }
  }

  @override
  Widget build(BuildContext context) => KkanyangSays(line: _line, height: widget.height);
}

enum ItemIcon { bag, coupon, medal7, shield, flame, coin }

class ItemImage extends StatelessWidget {
  const ItemImage(this.icon, {super.key, this.size = 24});

  final ItemIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/items/${icon.name}.png',
    width: size,
    height: size,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}
