import 'dart:math' as math;

import 'package:flutter/material.dart';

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

/// The app's full-width blue button: 48 px tall, 12 px radius, with a soft
/// glow and a small squeeze while it is held.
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

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: blue,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
    final icon = widget.icon;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? 0.965 : 1,
        duration: Duration(milliseconds: _down ? 90 : 260),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: AnimatedContainer(
          width: double.infinity,
          height: 48,
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: blue.withValues(alpha: _down ? 0.18 : 0.32),
                blurRadius: _down ? 8 : 18,
                offset: Offset(0, _down ? 2 : 8),
              ),
            ],
          ),
          child: icon == null
              ? FilledButton(
                  onPressed: widget.onPressed,
                  style: style,
                  child: widget.label,
                )
              : FilledButton.icon(
                  onPressed: widget.onPressed,
                  style: style,
                  icon: Icon(icon, size: 20),
                  label: widget.label,
                ),
        ),
      ),
    );
  }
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
