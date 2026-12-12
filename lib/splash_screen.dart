import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'common.dart';
import 'living_background.dart';
import 'plant_painter.dart';

/// Animated splash: the pot pops in, a drop lands, a seedling sprouts and the
/// name rises letter by letter. Then it hands over to [next].
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.next,
    this.style = PlantStyle.fern,
  });

  /// The user's chosen plant: it sprouts here and lends the splash its name.
  final PlantStyle style;

  /// Builds the screen to show after the splash.
  final WidgetBuilder next;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  bool _started = false;

  String get _name => widget.style.name;
  static const _degrees = math.pi / 180;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // Reduce motion: show the finished frame briefly.
      _clock.value = 1;
      Future.delayed(const Duration(milliseconds: 900), _leave);
    } else {
      _clock.forward().whenComplete(_leave);
    }
  }

  void _leave() {
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(fadeThroughRoute(Builder(builder: widget.next)));
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  PlantPose _pose() {
    final t = _clock.value;
    const pop = Curves.easeOutBack;
    return PlantPose(
      style: widget.style,
      stemLength: lerpDouble(
        12,
        46,
        Curves.easeOut.transform(seg(t, 0.285, 0.6)),
      )!,
      leafScales: [
        pop.transform(seg(t, 0.285, 0.5)),
        pop.transform(seg(t, 0.36, 0.57)),
        pop.transform(seg(t, 0.43, 0.64)),
        0,
        0,
        0,
        0,
        0,
      ],
      droop: 0,
      colorWilt: 0,
      tilt: 2 * math.sin(t * 2 * math.pi) * seg(t, 0.5, 0.8) * _degrees,
      sway: math.sin(t * 2 * math.pi) * seg(t, 0.5, 0.8),
      flowerScale: 0,
      flowerRotation: 0,
      drop: active(seg(t, 0.14, 0.29)),
      ripple: active(seg(t, 0.27, 0.5)),
      grow: active(seg(t, 0.285, 0.63)),
      ambient: t,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // The pool starts empty and fills as the first drop lands, ending
        // at the level the next screen opens with.
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, _) =>
                LivingBackground(level: _clock.value < 0.24 ? 0 : 0.10),
          ),
        ),
        _content(context),
      ],
    );
  }

  Widget _content(BuildContext context) {
    final plantWidth = MediaQuery.sizeOf(context).width * 0.6;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, plant) {
            final t = _clock.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: seg(t, 0, 0.12),
                  child: Transform.scale(
                    scale: lerpDouble(
                      0.5,
                      1,
                      Curves.easeOutBack.transform(seg(t, 0, 0.2)),
                    )!,
                    child: plant,
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var j = 0; j < _name.length; j++)
                      _letter(
                        _name[j],
                        seg(t, 0.42 + j * 0.05, 0.62 + j * 0.05),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Opacity(
                  opacity: Curves.easeOut.transform(seg(t, 0.66, 0.86)),
                  child: const Text(
                    'A glass of water grows a leaf.',
                    style: TextStyle(fontSize: 15, color: secondaryText),
                  ),
                ),
              ],
            );
          },
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(plantWidth, plantWidth * 190 / 200),
              painter: PlantPainter(pose: _pose, repaint: _clock),
            ),
          ),
        ),
      ),
    );
  }

  Widget _letter(String letter, double progress) {
    final rise = Curves.easeOutBack.transform(progress);
    return Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, 22 * (1 - rise)),
        child: Text(
          letter,
          style: const TextStyle(
            fontFamily: 'Fredoka',
            fontSize: 44,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: primaryText,
          ),
        ),
      ),
    );
  }
}
