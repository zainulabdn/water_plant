import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';
import 'plant_painter.dart';

/// The celebration shown when a plant reaches eight glasses and blooms.
/// Returns true if the user chose to grow another plant.
Future<bool> showCongrats(
  BuildContext context, {
  required PlantStyle style,
  required int streak,
}) async {
  final another = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 520),
    pageBuilder: (_, _, _) => _CongratsCard(style: style, streak: streak),
    transitionBuilder: (_, animation, _, child) {
      // The card springs up; closing just fades it away.
      final opening = animation.status != AnimationStatus.reverse;
      final spring = Curves.easeOutBack.transform(animation.value);
      return Opacity(
        opacity: Curves.easeOut.transform(animation.value),
        child: Transform.translate(
          offset: Offset(0, opening ? 40 * (1 - spring) : 0),
          child: Transform.scale(
            scale: opening ? 0.8 + 0.2 * spring : 1,
            child: child,
          ),
        ),
      );
    },
  );
  return another ?? false;
}

class _CongratsCard extends StatefulWidget {
  const _CongratsCard({required this.style, required this.streak});

  final PlantStyle style;
  final int streak;

  @override
  State<_CongratsCard> createState() => _CongratsCardState();
}

class _CongratsCardState extends State<_CongratsCard>
    with TickerProviderStateMixin {
  /// Content arrives in turn after the card has sprung up.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  /// Flowers rain down behind the plant for as long as the card is open.
  late final AnimationController _rain = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
      _rain.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _rain.dispose();
    super.dispose();
  }

  /// The bloomed plant, with its burst going off again and again.
  PlantPose _script(double t) {
    final swing = math.sin(t * 2 * math.pi);
    return PlantPose(
      style: widget.style,
      stemLength: 106,
      leafScales: const [1, 1, 1, 1, 1, 1, 1, 1],
      droop: 0,
      colorWilt: 0,
      tilt: 2 * swing * math.pi / 180,
      sway: swing,
      flowerScale: 1 + 0.08 * math.sin(seg(t, 0.05, 0.3) * math.pi),
      flowerRotation: 0,
      burst: active(seg(t, 0.05, 0.4)),
      ambient: t,
    );
  }

  Widget _rise(Widget child, double from, double to) {
    return AnimatedBuilder(
      animation: _intro,
      child: child,
      builder: (context, child) {
        final t = seg(_intro.value, from, to);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - Curves.easeOutCubic.transform(t))),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final streak = widget.streak;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: ConfettiPainter(
                      _rain,
                      colours: [style.petal, style.seed, style.leaf],
                      centre: style.flowerCentre,
                      loop: true,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScriptedPlant(
                      script: _script,
                      duration: const Duration(milliseconds: 3600),
                      width: 190,
                    ),
                    const SizedBox(height: 16),
                    _rise(
                      const Text(
                        'Congratulations!',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                        ),
                      ),
                      0.1,
                      0.5,
                    ),
                    const SizedBox(height: 8),
                    _rise(
                      Text(
                        '${style.name} bloomed. You drank all eight '
                        'glasses today.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: secondaryText,
                        ),
                      ),
                      0.22,
                      0.62,
                    ),
                    const SizedBox(height: 14),
                    _rise(
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: const ShapeDecoration(
                          color: Color(0xFFFAEEDA),
                          shape: StadiumBorder(),
                        ),
                        child: Text(
                          '$streak day streak',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF633806),
                          ),
                        ),
                      ),
                      0.34,
                      0.74,
                    ),
                    const SizedBox(height: 22),
                    _rise(
                      PrimaryButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        icon: Icons.local_florist_rounded,
                        label: const Text('Grow another plant'),
                      ),
                      0.5,
                      0.9,
                    ),
                    const SizedBox(height: 4),
                    _rise(
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        style: TextButton.styleFrom(
                          foregroundColor: secondaryText,
                        ),
                        child: const Text('Done'),
                      ),
                      0.6,
                      1,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
