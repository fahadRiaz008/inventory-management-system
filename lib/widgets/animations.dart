import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Signature "Aurora Glass" motion system for this app.
///
/// Every management system in the series gets its own living identity:
/// soft aurora gradients, glassy floating orbs, staggered entrances,
/// hover-lift cards and pulsing status dots — so the UI feels alive
/// instead of looking like a plain admin template.

/// Fades and slides its child in, optionally after [delay].
/// Use increasing delays on sibling cards for a staggered entrance.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 18),
    this.duration = const Duration(milliseconds: 560),
  });

  final Widget child;
  final Duration delay;
  final Offset offset;
  final Duration duration;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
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
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(
              widget.offset.dx * (1 - t),
              widget.offset.dy * (1 - t),
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Portfolio-style soft scroll reveal: the child stays hidden until it
/// scrolls into view, then glides up with a fade (56px rise,
/// easeOutCubic) — the same soft scroll animation as Fahad's portfolio.
/// Standing rule: every web app in this series uses this on cards and
/// sections.
class ScrollReveal extends StatefulWidget {
  const ScrollReveal({super.key, required this.child, this.rise = 56});

  final Widget child;
  final double rise;

  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  ScrollPosition? _position;
  bool _revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_check);
      _position = position;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_revealed || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final viewport = MediaQuery.sizeOf(context).height;
    if (top < viewport * 0.94) {
      _revealed = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        final t = _curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.rise * (1 - t)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Gently bobs its child up and down forever — for logos and hero icons.
class GentleFloat extends StatefulWidget {
  const GentleFloat({super.key, required this.child, this.distance = 6});

  final Widget child;
  final double distance;

  @override
  State<GentleFloat> createState() => _GentleFloatState();
}

class _GentleFloatState extends State<GentleFloat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final wave = math.sin(_controller.value * math.pi);
        return Transform.translate(
          offset: Offset(0, -widget.distance * wave),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Lifts and slightly scales its child while the mouse hovers over it,
/// with a soft coloured glow. Gives cards a tactile, premium feel on web.
class HoverLift extends StatefulWidget {
  const HoverLift({
    super.key,
    required this.child,
    this.glowColor,
    this.borderRadius = 18,
  });

  final Widget child;
  final Color? glowColor;
  final double borderRadius;

  @override
  State<HoverLift> createState() => _HoverLiftState();
}

class _HoverLiftState extends State<HoverLift> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final glow = widget.glowColor ?? const Color(0xFF059669);
    return ScrollReveal(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(0, _hovering ? -5 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: glow.withValues(alpha: _hovering ? 0.22 : 0.0),
                blurRadius: 26,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: AnimatedScale(
            scale: _hovering ? 1.012 : 1.0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// A status dot with an expanding pulse ring — used for low/out-of-stock
/// alerts so problems quietly draw the eye.
class PulsingDot extends StatefulWidget {
  const PulsingDot({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outer = widget.size * 2.4;
    return SizedBox(
      width: outer,
      height: outer,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: widget.size + (outer - widget.size) * t,
                height: widget.size + (outer - widget.size) * t,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.28 * (1 - t)),
                ),
              ),
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Slowly drifting aurora gradient backdrop: layered translucent orbs
/// that float at different speeds behind hero/sidebar content.
class AuroraOrbs extends StatefulWidget {
  const AuroraOrbs({super.key});

  @override
  State<AuroraOrbs> createState() => _AuroraOrbsState();
}

class _AuroraOrbsState extends State<AuroraOrbs>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _orb(double size, Color color, double dx, double dy) {
    return Transform.translate(
      offset: Offset(dx, dy),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.34),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final wave = math.sin(t * math.pi * 2);
          final wave2 = math.cos(t * math.pi * 2);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: -70,
                right: 40,
                child: _orb(230, Colors.white, 26 * wave, 14 * wave2),
              ),
              Positioned(
                bottom: -90,
                right: 220,
                child: _orb(
                  190,
                  const Color(0xFF5EEAD4),
                  -20 * wave2,
                  18 * wave,
                ),
              ),
              Positioned(
                top: -50,
                left: 180,
                child: _orb(
                  150,
                  const Color(0xFFF0ABFC),
                  16 * wave2,
                  -12 * wave,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Progress bar that grows once to its final position and stops —
/// like the portfolio timeline line (Fahad, 2026-12-21). It starts
/// only when it scrolls into view, so the user actually sees it move.
/// No shimmer, no looping motion.
class AnimatedGradientBar extends StatefulWidget {
  const AnimatedGradientBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 12,
    this.delay = Duration.zero,
  });

  final double value;
  final Color color;
  final double height;
  final Duration delay;

  @override
  State<AnimatedGradientBar> createState() => _AnimatedGradientBarState();
}

class _AnimatedGradientBarState extends State<AnimatedGradientBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200) + widget.delay,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      (300 + widget.delay.inMilliseconds) /
          (2200 + widget.delay.inMilliseconds),
      1,
      curve: Curves.easeOutCubic,
    ),
  );
  ScrollPosition? _position;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_check);
      _position = position;
      _position?.addListener(_check);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    if (_started || !mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final viewport = MediaQuery.sizeOf(context).height;
    if (top < viewport * 0.96) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_check);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final animated = _curve.value * widget.value.clamp(0.0, 1.0);
        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: animated,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    widget.color.withValues(alpha: 0.72),
                    widget.color,
                  ],
                ),
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Counts a number up from zero when it first appears (and animates
/// smoothly when the value changes). [format] turns the current
/// animated value into display text, e.g. money or compact numbers.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  final double value;
  final String Function(double) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) => Text(format(animated), style: style),
    );
  }
}

/// Animated two-series area chart (Claude-onboard idea, 2026-12-21):
/// lines draw left-to-right, gradient fill fades in, end dots pop.
class AnimatedFlowChart extends StatelessWidget {
  const AnimatedFlowChart({
    super.key,
    required this.inValues,
    required this.outValues,
    required this.labels,
    this.height = 190,
  });
  final List<double> inValues;
  final List<double> outValues;
  final List<String> labels;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeInOutCubic,
            builder: (context, t, _) => CustomPaint(
              size: Size(double.infinity, height),
              painter: _FlowPainter(
                inValues: inValues,
                outValues: outValues,
                progress: t,
                grid: AppColors.ink.withValues(alpha: 0.07),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < labels.length; i += 2)
              Text(labels[i],
                  style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
        ),
      ],
    );
  }
}

class _FlowPainter extends CustomPainter {
  _FlowPainter({
    required this.inValues,
    required this.outValues,
    required this.progress,
    required this.grid,
  });
  final List<double> inValues;
  final List<double> outValues;
  final double progress;
  final Color grid;

  Path _path(List<double> v, Size s, double maxV) {
    final p = Path();
    for (var i = 0; i < v.length; i++) {
      final x = v.length == 1 ? s.width / 2 : s.width * i / (v.length - 1);
      final y = s.height - 14 - (s.height - 34) * (v[i] / maxV);
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        final px = s.width * (i - 1) / (v.length - 1);
        final py = s.height - 14 - (s.height - 34) * (v[i - 1] / maxV);
        p.cubicTo((px + x) / 2, py, (px + x) / 2, y, x, y);
      }
    }
    return p;
  }

  void _draw(Canvas c, Size s, List<double> v, double maxV, Color color) {
    if (v.isEmpty) return;
    final path = _path(v, s, maxV);
    final fill = Path.from(path)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    c.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.28 * progress),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & s),
    );
    for (final m in path.computeMetrics()) {
      c.drawPath(
        m.extractPath(0, m.length * progress),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    // End dot pops in when the line arrives.
    if (progress > 0.92) {
      final lastY = s.height - 14 - (s.height - 34) * (v.last / maxV);
      final r = 5.5 * ((progress - 0.92) / 0.08);
      c.drawCircle(Offset(s.width - 2, lastY), r + 4,
          Paint()..color = color.withValues(alpha: 0.25));
      c.drawCircle(Offset(s.width - 2, lastY), r, Paint()..color = color);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 1; i <= 3; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final maxV = math.max(
      1.0,
      [...inValues, ...outValues].fold<double>(0, math.max),
    );
    _draw(canvas, size, outValues, maxV, AppColors.warning);
    _draw(canvas, size, inValues, maxV, AppColors.success);
  }

  @override
  bool shouldRepaint(_FlowPainter old) => old.progress != progress;
}

/// Animated donut that sweeps in (reports category share).
class AnimatedDonut extends StatelessWidget {
  const AnimatedDonut({
    super.key,
    required this.values,
    required this.colors,
    required this.centerLabel,
    required this.centerValue,
    this.size = 170,
  });
  final List<double> values;
  final List<Color> colors;
  final String centerLabel;
  final String centerValue;
  final double size;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: _DonutPainter(
                values: values,
                colors: colors,
                progress: t,
                track: AppColors.ink.withValues(alpha: 0.07),
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(centerValue,
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                Text(centerLabel,
                    style: TextStyle(color: AppColors.muted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.progress,
    required this.track,
  });
  final List<double> values;
  final List<Color> colors;
  final double progress;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.13;
    canvas.drawArc(
      rect.deflate(stroke / 2),
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = math.pi * 2 * (values[i] / total) * progress;
      if (sweep > 0.02) {
        canvas.drawArc(
          rect.deflate(stroke / 2),
          start,
          math.max(0, sweep - 0.03),
          false,
          Paint()
            ..color = colors[i % colors.length]
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..strokeCap = StrokeCap.round,
        );
      }
      start += math.pi * 2 * (values[i] / total) * progress;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.progress != progress;
}
