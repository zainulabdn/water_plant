import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'common.dart';
import 'living_background.dart';
import 'plant_painter.dart';

const _degrees = math.pi / 180;
const _pop = Curves.easeOutBack;

/// Three swipeable pages that tell the app's rules with one plant: it grows
/// and blooms, then wilts, following the swipe under your finger. Calls
/// [onDone] when the user finishes or skips.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Page {
  const _Page(this.title, this.body);

  final String title;
  final String body;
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
    ),
    _Page(
      'Eight glasses and it blooms',
      'Reach your eight glasses for the day to see the flower open.',
    ),
    _Page(
      'Skip a day and it wilts',
      'Keep your streak going. If you miss a day, one glass brings it back.',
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
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _pages,
            builder: (context, _) {
              // Water rises for the first two pages and drains on the wilt.
              final p = _page;
              final level = p <= 1
                  ? lerpDouble(0.10, 0.24, p)!
                  : lerpDouble(0.24, 0.05, (p - 1).clamp(0.0, 1.0))!;
              return LivingBackground(level: level);
            },
          ),
        ),
        _screen(context),
      ],
    );
  }

  Widget _screen(BuildContext context) {
    final plantWidth = MediaQuery.sizeOf(context).width * 0.6;
    return Scaffold(
      backgroundColor: Colors.transparent,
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
                  child: Stack(
                    children: [
                      PageView.builder(
                        controller: _pages,
                        itemCount: _content.length,
                        itemBuilder: (context, index) => _buildPage(index),
                      ),
                      // One plant stays put above the text and acts out the
                      // story as the pages are dragged.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 0,
                        bottom: _textHeight,
                        child: IgnorePointer(
                          child: Align(
                            alignment: const Alignment(0, 0.55),
                            child: ScriptedPlant(
                              script: (t) => _storyPose(_page, t),
                              duration: const Duration(milliseconds: 5200),
                              width: plantWidth,
                            ),
                          ),
                        ),
                      ),
                    ],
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

  static const _textHeight = 150.0;

  /// One page of text. It slides and fades faster than the swipe, which
  /// gives the page some depth against the plant that stays in place.
  Widget _buildPage(int index) {
    final page = _content[index];
    return AnimatedBuilder(
      animation: _pages,
      builder: (context, _) {
        final delta = index - _page; // 0 when centred, +-1 a page away
        final away = delta.abs().clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            children: [
              const Spacer(),
              SizedBox(
                height: _textHeight,
                child: Opacity(
                  opacity: (1 - away * 1.6).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(delta * 60, 0),
                    child: Column(
                      children: [
                        Text(
                          page.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Fredoka',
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
              ),
            ],
          ),
        );
      },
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

// ---- The story the plant acts out -------------------------------------------

double _stemFor(double leaves) => leaves <= 0 ? 12 : leaves * 12 + 10;

/// The plant at page position [p] (0 to 2, fractions while swiping), with
/// [t] looping 0 to 1 for the idle sway. From page 0 to 1 it grows from two
/// leaves to eight and opens its flower; from 1 to 2 it wilts.
PlantPose _storyPose(double p, double t) {
  final swing = math.sin(t * 2 * math.pi);
  if (p <= 1) {
    final glasses = 2 + 6 * Curves.easeInOut.transform(p.clamp(0.0, 1.0));
    final opening = seg(p, 0.78, 1);
    final flower = _pop.transform(seg(opening, 0, 0.3));
    // Resting on the first page, a drop falls now and then.
    final idle = p < 0.03;
    return PlantPose(
      style: PlantStyle.fern,
      stemLength: _stemFor(glasses),
      leafScales: [
        for (var i = 0; i < 8; i++)
          _pop.transform((glasses - i).clamp(0.0, 1.0)),
      ],
      droop: 0,
      colorWilt: 0,
      tilt: 2 * swing * _degrees,
      sway: swing,
      flowerScale: flower,
      flowerRotation: -120 * (1 - flower.clamp(0.0, 1.0)) * _degrees,
      bloom: opening > 0 && opening < 1 ? opening : null,
      drop: idle ? active(seg(t, 0.12, 0.2)) : null,
      ripple: idle ? active(seg(t, 0.19, 0.31)) : null,
      grow: idle ? active(seg(t, 0.2, 0.38)) : null,
      visitors: p > 0.97,
      ambient: t,
    );
  }
  final w = seg(p, 1.08, 1.9);
  final wilt = const MildOvershoot().transform(w);
  final still = 1 - w;
  return PlantPose(
    style: PlantStyle.fern,
    stemLength: lerpDouble(_stemFor(8), _stemFor(3), w)!,
    leafScales: [for (var i = 0; i < 8; i++) i < 3 ? 1.0 : 1 - w],
    droop: wilt,
    colorWilt: Curves.easeOut.transform(seg(p, 1.08, 1.7)),
    tilt: (2 * swing * still + 16 * wilt) * _degrees,
    sway: swing * still,
    flowerScale: 1 - seg(p, 1.0, 1.3),
    flowerRotation: 0,
    ambient: t,
  );
}
