import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'plant_painter.dart';

// Shared colours, curves and small animated widgets used by every screen.

const blue = Color(0xFF378ADD);
const primaryText = Color(0xFF1F1F1F);
const secondaryText = Color(0xFF6B6B6B);
const emptyDroplet = Color(0xFFB4B2A9);

/// easeOutBack with a smaller overshoot, for the wilt tilt.
class MildOvershoot extends Curve {
  const MildOvershoot();

  @override
  double transformInternal(double t) {
    const s = 0.9;
    final u = t - 1;
    return u * u * ((s + 1) * u + s) + 1;
  }
}

/// How far [t] is through the window [from]..[to], clamped to 0..1.
double seg(double t, double from, double to) =>
    ((t - from) / (to - from)).clamp(0.0, 1.0);

/// [p] if it is strictly inside 0..1, else null (the effect is idle).
double? active(double p) => p > 0 && p < 1 ? p : null;

/// Fades and gently scales the new screen in over the old one.
Route<T> fadeThroughRoute<T>(Widget screen) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 550),
    pageBuilder: (_, _, _) => screen,
    transitionsBuilder: (_, animation, _, child) {
      final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// A wave of water rises up the screen and the new screen is revealed
/// beneath it.
Route<T> waveRoute<T>(Widget screen) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 1150),
    reverseTransitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (_, _, _) => screen,
    transitionsBuilder: (context, animation, _, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      return AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) {
          final t = animation.value;
          if (t >= 1) return child!;
          return Stack(
            fit: StackFit.expand,
            children: [
              ClipPath(clipper: _WaveClipper(t), child: child),
              IgnorePointer(child: CustomPaint(painter: _WaveFrontPainter(t))),
            ],
          );
        },
      );
    },
  );
}

/// The y of the wave front at [x], for transition progress [t].
double _waveFrontY(double x, Size size, double t) {
  final rise = Curves.easeInOutCubic.transform(t);
  final base = size.height * (1.12 - 1.3 * rise);
  final u = x / size.width * 2 * math.pi;
  return base + 16 * math.sin(u * 1.3 + t * 9) + 7 * math.sin(u * 2.9 - t * 13);
}

Path _wavePath(Size size, double t, {double lift = 0, bool below = true}) {
  final path = Path()..moveTo(0, below ? size.height : -200);
  for (var x = 0.0; x <= size.width + 8; x += 8) {
    path.lineTo(x, _waveFrontY(x, size, t) - lift);
  }
  return path
    ..lineTo(size.width, below ? size.height : -200)
    ..close();
}

class _WaveClipper extends CustomClipper<Path> {
  const _WaveClipper(this.t);
  final double t;

  @override
  Path getClip(Size size) => _wavePath(size, t);

  @override
  bool shouldReclip(_WaveClipper old) => old.t != t;
}

/// The crest of the wave: a band of water with foam along its top edge.
class _WaveFrontPainter extends CustomPainter {
  const _WaveFrontPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // The band is thick mid-way and thins out as the wave leaves.
    final thick = 110 * math.sin(t * math.pi).clamp(0.0, 1.0) + 8;
    final crest = Path.combine(
      PathOperation.difference,
      _wavePath(size, t, lift: thick),
      _wavePath(size, t, lift: -thick * 0.25),
    );
    final top = _waveFrontY(size.width / 2, size, t) - thick;
    canvas.drawPath(
      crest,
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xF28ECBFB), Color(0xE6378ADD), Color(0x00378ADD)],
              stops: [0, 0.6, 1],
            ).createShader(
              Rect.fromLTWH(0, top - 30, size.width, thick * 1.4 + 60),
            ),
    );
    final foam = Path();
    for (var x = 0.0; x <= size.width + 8; x += 8) {
      final y = _waveFrontY(x, size, t) - thick + 2;
      x == 0 ? foam.moveTo(x, y) : foam.lineTo(x, y);
    }
    canvas.drawPath(
      foam,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_WaveFrontPainter old) => old.t != t;
}

/// The app's full-width blue button: a glassy 3D key. The 48 px face sits
/// on a darker base and sinks into it while held; a gloss covers the top
/// half and a soft sheen sweeps across every few seconds.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
  });

  final VoidCallback onPressed;
  final Widget label;
  final IconData? icon;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton>
    with SingleTickerProviderStateMixin {
  static const _depth = 6.0;
  static const _radius = 14.0;
  static const _faceTop = Color(0xFF6DB4F5);
  static const _faceBottom = Color(0xFF2B7AD0);
  static const _base = Color(0xFF1C5BA3);

  late final AnimationController _sheen = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  bool _down = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sheen.stop();
    } else if (!_sheen.isAnimating) {
      _sheen.repeat();
    }
  }

  @override
  void dispose() {
    _sheen.dispose();
    super.dispose();
  }

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  void _tap() {
    HapticFeedback.lightImpact();
    widget.onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final icon = widget.icon;
    final sink = _down ? _depth - 1.5 : 0.0;
    final radius = BorderRadius.circular(_radius);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: _tap,
        child: SizedBox(
          width: double.infinity,
          height: 48 + _depth,
          child: Stack(
            children: [
              // The base the face sinks into, with a coloured glow below.
              Positioned.fill(
                top: _depth,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  decoration: BoxDecoration(
                    color: _base,
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                        color: blue.withValues(alpha: _down ? 0.2 : 0.38),
                        blurRadius: _down ? 8 : 20,
                        offset: Offset(0, _down ? 3 : 10),
                      ),
                    ],
                  ),
                ),
              ),
              // The glass face.
              AnimatedPositioned(
                duration: Duration(milliseconds: _down ? 70 : 240),
                curve: _down ? Curves.easeOut : Curves.easeOutBack,
                left: 0,
                right: 0,
                top: sink,
                height: 48,
                child: ClipRRect(
                  borderRadius: radius,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [_faceTop, blue, _faceBottom],
                        stops: [0, 0.55, 1],
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(painter: _GlassPainter(_sheen, _radius)),
                        Center(
                          child: IconTheme(
                            data: const IconThemeData(
                              color: Colors.white,
                              size: 20,
                            ),
                            child: DefaultTextStyle(
                              style: const TextStyle(
                                fontFamily: 'Fredoka',
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: Colors.white,
                                letterSpacing: 0.2,
                                shadows: [
                                  Shadow(
                                    color: Color(0x551C5BA3),
                                    offset: Offset(0, 1),
                                    blurRadius: 2,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (icon != null) ...[
                                    Icon(icon),
                                    const SizedBox(width: 8),
                                  ],
                                  widget.label,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The glass on the button face: a gloss over the top half, a bright rim
/// along the top edge, a darker lip at the bottom and a moving sheen.
class _GlassPainter extends CustomPainter {
  _GlassPainter(this.sheen, this.radius) : super(repaint: sheen);

  final Animation<double> sheen;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Gloss: a rounded pane inset from the edges, fading downwards.
    final gloss = RRect.fromRectAndCorners(
      Rect.fromLTWH(3, 2.5, size.width - 6, size.height * 0.48),
      topLeft: Radius.circular(radius - 3),
      topRight: Radius.circular(radius - 3),
      bottomLeft: Radius.circular(size.height * 0.3),
      bottomRight: Radius.circular(size.height * 0.3),
    );
    canvas.drawRRect(
      gloss,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x73FFFFFF), Color(0x0DFFFFFF)],
        ).createShader(gloss.outerRect),
    );

    // Bottom lip, so the face reads as thick glass.
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 9, size.width, 9),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x001C5BA3), Color(0x591C5BA3)],
        ).createShader(Rect.fromLTWH(0, size.height - 9, size.width, 9)),
    );

    // Bright rim, strongest along the top edge.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(0.75),
        Radius.circular(radius - 0.75),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xB3FFFFFF), Color(0x1AFFFFFF), Color(0x00FFFFFF)],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );

    // Sheen: a slanted band crossing in the first third of each loop.
    final t = sheen.value;
    if (t > 0 && t < 0.34) {
      final p = Curves.easeInOut.transform(t / 0.34);
      final band = size.height * 1.4;
      final x = -band + p * (size.width + 2 * band);
      canvas.save();
      canvas.transform(Matrix4.skewX(-0.35).storage);
      final r = Rect.fromLTWH(x, 0, band, size.height);
      canvas.drawRect(
        r.shift(Offset(size.height * 0.35 / 2, 0)),
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0x47FFFFFF), Color(0x00FFFFFF)],
          ).createShader(r.shift(Offset(size.height * 0.35 / 2, 0))),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.radius != radius;
}

/// A plant that plays a scripted pose in a loop (or once), for the splash
/// and onboarding screens. [script] maps progress 0..1 to a pose.
class ScriptedPlant extends StatefulWidget {
  const ScriptedPlant({
    super.key,
    required this.script,
    required this.duration,
    required this.width,
    this.loop = true,
    this.onDone,
  });

  final PlantPose Function(double t) script;
  final Duration duration;
  final double width;
  final bool loop;
  final VoidCallback? onDone;

  @override
  State<ScriptedPlant> createState() => _ScriptedPlantState();
}

class _ScriptedPlantState extends State<ScriptedPlant>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.loop) {
      _clock.repeat();
    } else {
      _clock.forward().whenComplete(() {
        if (mounted) widget.onDone?.call();
      });
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(widget.width, widget.width * 190 / 200),
        painter: PlantPainter(
          pose: () => widget.script(_clock.value),
          repaint: _clock,
        ),
      ),
    );
  }
}

/// Little flowers and dots that rain down when the plant blooms, in the
/// plant's own colours.
class ConfettiPainter extends CustomPainter {
  ConfettiPainter(
    this.progress, {
    required this.colours,
    required this.centre,
    this.loop = false,
  }) : super(repaint: progress);

  final Animation<double> progress;

  /// Petal colours to cycle through.
  final List<Color> colours;

  /// Colour of each little flower's centre.
  final Color centre;

  /// When true the rain repeats seamlessly instead of playing once.
  final bool loop;

  static final List<_Piece> _pieces = () {
    final random = math.Random(8);
    return [
      for (var i = 0; i < 44; i++)
        _Piece(
          x: random.nextDouble(),
          delay: random.nextDouble() * 0.35,
          speed: 0.75 + random.nextDouble() * 0.5,
          drift: (random.nextDouble() - 0.5) * 0.25,
          wobble: 1 + random.nextDouble() * 3,
          spin: (random.nextDouble() - 0.5) * 10,
          size: 5 + random.nextDouble() * 5,
          colour: i,
          round: i % 4 == 0,
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (!loop && (t <= 0 || t >= 1)) return;
    final paint = Paint();
    final middle = Paint();
    final count = loop ? 16 : _pieces.length;
    for (var i = 0; i < count; i++) {
      final piece = _pieces[i];
      final life = loop
          ? (t + piece.x * 7 + piece.delay) % 1.0
          : seg(t, piece.delay, piece.delay + 0.65 / piece.speed);
      if (life <= 0 || life >= 1) continue;
      final fall = Curves.easeIn.transform(life) * 0.4 + life * 0.6;
      final x =
          (piece.x +
              piece.drift * life +
              0.03 * math.sin(life * piece.wobble * 2 * math.pi)) *
          size.width;
      final y = -20 + fall * (size.height + 40);
      final fade = life < 0.75 ? 1.0 : (1 - life) / 0.25;
      final alpha = fade * (loop ? 0.55 : 1);
      paint.color = colours[piece.colour % colours.length].withValues(
        alpha: alpha,
      );
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(piece.spin * life);
      if (piece.round) {
        canvas.drawCircle(Offset.zero, piece.size * 0.4, paint);
      } else {
        // A five-petal flower, tumbling as it falls.
        final r = piece.size * 0.42;
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * math.pi / 5;
          canvas.drawCircle(
            Offset(math.cos(a), math.sin(a)) * r,
            r * 0.78,
            paint,
          );
        }
        middle.color = centre.withValues(alpha: alpha);
        canvas.drawCircle(Offset.zero, r * 0.62, middle);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.colours != colours ||
      oldDelegate.centre != centre;
}

class _Piece {
  const _Piece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.wobble,
    required this.spin,
    required this.size,
    required this.colour,
    required this.round,
  });

  final double x;
  final double delay;
  final double speed;
  final double drift;
  final double wobble;
  final double spin;
  final double size;
  final int colour;
  final bool round;
}
