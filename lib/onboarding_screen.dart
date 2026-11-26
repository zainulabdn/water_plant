import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'common.dart';
import 'plant_painter.dart';

const _degrees = math.pi / 180;
const _pop = Curves.easeOutBack;

/// Three swipeable pages, each with a looping plant animation that shows one
/// rule of the app. Calls [onDone] when the user finishes or skips.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Page {
  const _Page(this.title, this.body, this.script, this.loopMs);

  final String title;
  final String body;
  final PlantPose Function(double t) script;
  final int loopMs;
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pages = PageController();

  /// Plays once when the screen opens: content rises into place.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..forward();

  static const _content = [
    _Page(
      'Every glass grows a leaf',
      'Log a glass of water and your plant sprouts a new leaf.',
      _growScript,
      5200,
    ),
    _Page(
      'Eight glasses and it blooms',
      'Reach your eight glasses for the day to see the flower open.',
      _bloomScript,
      5200,
    ),
    _Page(
      'Skip a day and it wilts',
      'Keep your streak going. If you miss a day, one glass brings it back.',
      _wiltScript,
      6400,
    ),
  ];

  double get _page => _pages.hasClients && _pages.position.haveDimensions
      ? (_pages.page ?? 0)
      : 0;

  @override
  void dispose() {
    _pages.dispose();
    _intro.dispose();
    super.dispose();
  }

  void _next() {
    if (_page.round() >= _content.length - 1) {
      widget.onDone();
    } else {
      _pages.nextPage(
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final plantWidth = MediaQuery.sizeOf(context).width * 0.6;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: TextButton(
                  onPressed: widget.onDone,
                  style: TextButton.styleFrom(foregroundColor: secondaryText),
                  child: const Text('Skip'),
                ),
              ),
            ),
            Expanded(
              child: FadeTransition(
                opacity: _intro.drive(CurveTween(curve: Curves.easeOut)),
                child: SlideTransition(
                  position:
                      Tween(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(
                        _intro.drive(CurveTween(curve: Curves.easeOutCubic)),
                      ),
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _content.length,
                    itemBuilder: (context, index) =>
                        _buildPage(index, plantWidth),
                  ),
                ),
              ),
            ),
            _buildDots(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 1.2), end: Offset.zero)
                    .animate(
                      _intro.drive(
                        CurveTween(
                          curve: const Interval(
                            0.3,
                            1,
                            curve: Curves.easeOutBack,
                          ),
                        ),
                      ),
                    ),
                child: AnimatedBuilder(
                  animation: _pages,
                  builder: (context, _) {
                    final last = _page.round() >= _content.length - 1;
                    return PrimaryButton(
                      onPressed: _next,
                      label: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Text(
                          last ? 'Get started' : 'Next',
                          key: ValueKey(last),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One page. The plant and the text move at different speeds while the
  /// page is dragged, which gives the swipe some depth.
  Widget _buildPage(int index, double plantWidth) {
    final page = _content[index];
    return AnimatedBuilder(
      animation: _pages,
      builder: (context, plant) {
        final delta = index - _page; // 0 when centred, +-1 a page away
        final away = delta.abs().clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Transform.translate(
                offset: Offset(-delta * 70, 0),
                child: Transform.scale(scale: 1 - 0.22 * away, child: plant),
              ),
              const SizedBox(height: 36),
              Opacity(
                opacity: (1 - away * 1.6).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(delta * 60, 0),
                  child: Column(
                    children: [
                      Text(
                        page.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        page.body,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.4,
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: ScriptedPlant(
        script: page.script,
        duration: Duration(milliseconds: page.loopMs),
        width: plantWidth,
      ),
    );
  }

  /// Page dots: the active one stretches into a pill as you swipe.
  Widget _buildDots() {
    return AnimatedBuilder(
      animation: _pages,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _content.length; i++)
              () {
                final near = (1 - (i - _page).abs()).clamp(0.0, 1.0);
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: lerpDouble(8, 26, near),
                  height: 8,
                  decoration: ShapeDecoration(
                    color: Color.lerp(emptyDroplet, blue, near),
                    shape: const StadiumBorder(),
                  ),
                );
              }(),
          ],
        );
      },
    );
  }
}

// ---- Looping plant scripts --------------------------------------------------

double _swing(double t, int cycles) => math.sin(t * 2 * math.pi * cycles);

double _stemFor(double leaves) => leaves <= 0 ? 12 : leaves * 12 + 10;

/// Page 1: three drops fall, three leaves grow, then the plant resets.
PlantPose _growScript(double t) {
  const starts = [0.08, 0.32, 0.56];
  final reset = 1 - Curves.easeIn.transform(seg(t, 0.9, 1));
  final leaves = List<double>.filled(8, 0);
  var grown = 0.0;
  double? drop, ripple, grow;
  for (var k = 0; k < starts.length; k++) {
    final s = starts[k];
    final landed = s + 0.073; // 380 ms into a 5.2 s loop
    leaves[k] = _pop.transform(seg(t, landed, landed + 0.106)) * reset;
    grown += Curves.easeOut.transform(seg(t, landed, landed + 0.096));
    drop ??= active(seg(t, s, s + 0.077));
    ripple ??= active(seg(t, s + 0.067, s + 0.183));
    grow ??= active(seg(t, landed, landed + 0.173));
  }
  final swing = _swing(t, 1);
  return PlantPose(
    style: PlantStyle.fern,
    stemLength: lerpDouble(12, _stemFor(grown), reset)!,
    leafScales: leaves,
    droop: 0,
    colorWilt: 0,
    tilt: 2 * swing * _degrees,
    sway: swing,
    flowerScale: 0,
    flowerRotation: 0,
    drop: drop,
    ripple: ripple,
    grow: grow,
    ambient: t,
  );
}

/// Page 2: the eighth glass lands and the flower opens with a burst.
PlantPose _bloomScript(double t) {
  const s = 0.12;
  const landed = s + 0.073;
  final reset = 1 - Curves.easeIn.transform(seg(t, 0.9, 1));
  final eighth = _pop.transform(seg(t, landed, landed + 0.106)) * reset;
  final stemT = Curves.easeOut.transform(seg(t, landed, landed + 0.096));
  final flower = _pop.transform(seg(t, landed, landed + 0.135)) * reset;
  final swing = _swing(t, 1);
  return PlantPose(
    style: PlantStyle.sunny,
    stemLength: lerpDouble(_stemFor(7), _stemFor(8), stemT * reset)!,
    leafScales: [1, 1, 1, 1, 1, 1, 1, eighth],
    droop: 0,
    colorWilt: 0,
    tilt: 2 * swing * _degrees,
    sway: swing,
    flowerScale: flower,
    flowerRotation: -120 * (1 - flower.clamp(0.0, 1.2)) * _degrees,
    drop: active(seg(t, s, s + 0.077)),
    ripple: active(seg(t, s + 0.067, s + 0.183)),
    grow: active(seg(t, landed, landed + 0.173)),
    burst: active(seg(t, landed + 0.067, landed + 0.24)),
    ambient: t,
  );
}

/// Page 3: the plant wilts, then one drop revives it.
PlantPose _wiltScript(double t) {
  const s = 0.56; // the reviving drop
  final down = seg(t, 0.1, 0.26);
  final up = seg(t, s + 0.06, s + 0.22);
  final wilt =
      const MildOvershoot().transform(down) -
      const MildOvershoot().transform(up);
  final colour =
      Curves.easeOut.transform(seg(t, 0.1, 0.225)) -
      Curves.easeOut.transform(seg(t, s + 0.06, s + 0.185));
  final w = wilt.clamp(0.0, 1.0);
  final swing = _swing(t, 1) * (1 - w);
  return PlantPose(
    style: PlantStyle.rosie,
    stemLength: lerpDouble(_stemFor(5), _stemFor(3), w)!,
    leafScales: [1, 1, 1, 1 - w, 1 - w, 0, 0, 0],
    droop: wilt,
    colorWilt: colour.clamp(0.0, 1.0),
    tilt: (2 * swing + 16 * wilt) * _degrees,
    sway: swing,
    flowerScale: 0,
    flowerRotation: 0,
    drop: active(seg(t, s, s + 0.063)),
    ripple: active(seg(t, s + 0.055, s + 0.15)),
    grow: active(seg(t, s + 0.22, s + 0.36)),
    ambient: t,
  );
}
