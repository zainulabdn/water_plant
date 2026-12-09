import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'motion_hub.dart';

/// The colours of the sky at a given time of day.
class Sky {
  const Sky(this.top, this.middle, this.bottom, this.night);

  final Color top;
  final Color middle;
  final Color bottom;

  /// 0 in daylight, 1 in the middle of the night (stars and moon).
  final double night;

  /// Whether text drawn straight on the sky should be light.
  bool get dark => top.computeLuminance() < 0.45;

  static const _keys = <(double, Sky)>[
    (0, Sky(Color(0xFF0B1433), Color(0xFF182759), Color(0xFF2A3D73), 1)),
    (4.5, Sky(Color(0xFF0B1433), Color(0xFF182759), Color(0xFF2A3D73), 1)),
    (5.6, Sky(Color(0xFF3F3A70), Color(0xFF8A6A98), Color(0xFFE0A890), 0.45)),
    (6.5, Sky(Color(0xFFFFC9A3), Color(0xFFFFEBDD), Color(0xFFF6F4EA), 0)),
    (9, Sky(Color(0xFFDDEEFF), Color(0xFFFFFFFF), Color(0xFFF1F9F0), 0)),
    (16, Sky(Color(0xFFDDEEFF), Color(0xFFFFFFFF), Color(0xFFF1F9F0), 0)),
    (18.3, Sky(Color(0xFFFFB083), Color(0xFFFFDCC8), Color(0xFFF7EDEE), 0)),
    (19.3, Sky(Color(0xFF453C78), Color(0xFF8E6A9A), Color(0xFFD9A08E), 0.45)),
    (20.3, Sky(Color(0xFF0B1433), Color(0xFF182759), Color(0xFF2A3D73), 1)),
    (24, Sky(Color(0xFF0B1433), Color(0xFF182759), Color(0xFF2A3D73), 1)),
  ];

  /// The sky at [hour] (0 to 24, fractions allowed).
  static Sky at(double hour) {
    final h = hour.clamp(0.0, 24.0);
    for (var i = 1; i < _keys.length; i++) {
      final (h1, b) = _keys[i];
      if (h > h1) continue;
      final (h0, a) = _keys[i - 1];
      final t = h1 == h0 ? 0.0 : (h - h0) / (h1 - h0);
      return Sky(
        Color.lerp(a.top, b.top, t)!,
        Color.lerp(a.middle, b.middle, t)!,
        Color.lerp(a.bottom, b.bottom, t)!,
        a.night + (b.night - a.night) * t,
      );
    }
    return _keys.last.$2;
  }

  static Sky of(DateTime time) => at(time.hour + time.minute / 60);

  static const _neon = Sky(
    Color(0xFF07061A),
    Color(0xFF150B36),
    Color(0xFF2A1152),
    1,
  );
  static const _paper = Sky(
    Color(0xFFF8F3E8),
    Color(0xFFF6F0E3),
    Color(0xFFEFE7D6),
    0,
  );

  /// The sky for a look: only the Sky look follows the time of day.
  static Sky forLook(AppLook look, double hour) => switch (look) {
    AppLook.sky => at(hour),
    AppLook.neon => _neon,
    AppLook.paper => _paper,
  };
}

/// The moving backdrop behind every screen: a sky that follows the time of
/// day, drifting colour clouds, rising bubbles, a little weather, and a
/// pool of shader-drawn water that ripples where it is touched. [level] is
/// how much of the screen height the water fills (0..1).
class LivingBackground extends StatefulWidget {
  const LivingBackground({
    super.key,
    this.level = 0,
    this.warm = const Color(0xFFD4537E),
    this.cool = const Color(0xFF639922),
    this.calm = false,
    this.hour = 12,
    this.look = AppLook.sky,
    this.interactive = true,
    this.weather = false,
  });

  final double level;
  final Color warm;
  final Color cool;

  /// Freezes the motion (calm mode / reduced motion).
  final bool calm;

  /// Time of day, 0 to 24: the sky follows it from sunrise to starry night.
  final double hour;

  final AppLook look;

  /// Whether touches ripple the water and push the bubbles, and the phone's
  /// tilt leans the surface. Only right for a full-screen background.
  final bool interactive;

  /// Whether passing showers and fireflies may appear.
  final bool weather;

  @override
  State<LivingBackground> createState() => _LivingBackgroundState();
}

class _LivingBackgroundState extends State<LivingBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  bool _visible = true;
  ui.FragmentShader? _water;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _water = MotionHub.water?.fragmentShader();
  }

  /// Nothing moves while the app is in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    _sync();
  }

  bool get _still =>
      !_visible || widget.calm || MediaQuery.disableAnimationsOf(context);

  void _sync() {
    if (_still) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LivingBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    _water?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.interactive && !_still;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: widget.level),
      duration: const Duration(milliseconds: 1300),
      curve: Curves.easeOutBack,
      builder: (context, level, _) => RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _LivingPainter(
            _clock,
            sky: Sky.forLook(widget.look, widget.hour),
            look: widget.look,
            live: live,
            weather: widget.weather && !_still,
            shader: _water,
            level: level,
            target: widget.level,
            warm: widget.warm,
            cool: widget.cool,
          ),
        ),
      ),
    );
  }
}

class _Bubble {
  const _Bubble(this.x, this.offset, this.speed, this.radius, this.wobble);
  final double x;
  final double offset;
  final int speed;
  final double radius;
  final int wobble;
}

class _LivingPainter extends CustomPainter {
  _LivingPainter(
    this.clock, {
    required this.sky,
    required this.look,
    required this.live,
    required this.weather,
    required this.shader,
    required this.level,
    required this.target,
    required this.warm,
    required this.cool,
  }) : super(repaint: Listenable.merge([clock, if (live) MotionHub.tilt]));

  final Animation<double> clock;
  final Sky sky;
  final AppLook look;
  final bool live;
  final bool weather;
  final ui.FragmentShader? shader;
  final double level;
  final double target;
  final Color warm;
  final Color cool;

  static const _blue = Color(0xFF378ADD);
  static const _cyan = Color(0xFF22E1FF);
  static const _magenta = Color(0xFFFF3DCB);

  static final List<({double dx, double dy, double r})> _stars = () {
    final random = math.Random(5);
    return [
      for (var i = 0; i < 46; i++)
        (
          dx: random.nextDouble(),
          dy: random.nextDouble(),
          r: 0.6 + random.nextDouble() * 1.1,
        ),
    ];
  }();

  static final List<_Bubble> _bubbles = () {
    final random = math.Random(21);
    return [
      for (var i = 0; i < 18; i++)
        _Bubble(
          random.nextDouble(),
          random.nextDouble(),
          1 + random.nextInt(2),
          3 + random.nextDouble() * 8,
          1 + random.nextInt(3),
        ),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    final a = t * 2 * math.pi;
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final now = MotionHub.now;
    final neon = look == AppLook.neon;
    final paper = look == AppLook.paper;

    // Sky.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky.top, sky.middle, sky.bottom],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
    final night = sky.night;
    final day = 1 - night;

    // Sun: a soft glowing disc, by day.
    if (day > 0.02 && !paper) {
      final sun = Offset(w * 0.14, h * 0.2 + 6 * math.sin(a));
      canvas.drawCircle(
        sun,
        w * 0.42,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE9A8).withValues(alpha: 0.55 * day),
              const Color(0xFFFFE9A8).withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: sun, radius: w * 0.42)),
      );
    }

    // Stars and a crescent moon, by night.
    if (night > 0.02) {
      final star = Paint();
      for (var i = 0; i < _stars.length; i++) {
        final st = _stars[i];
        final twinkle = 0.55 + 0.45 * math.sin(a * (2 + i % 4) + i * 1.7);
        star.color = (neon && i.isEven ? _cyan : Colors.white).withValues(
          alpha: night * twinkle * 0.9,
        );
        canvas.drawCircle(Offset(st.dx * w, st.dy * h * 0.62), st.r, star);
      }
      if (!neon) {
        final moon = Offset(w * 0.8, h * 0.2 + 4 * math.sin(a));
        canvas.drawCircle(
          moon,
          46,
          Paint()
            ..shader = RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.28 * night),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromCircle(center: moon, radius: 46)),
        );
        canvas.drawPath(
          Path.combine(
            PathOperation.difference,
            Path()..addOval(Rect.fromCircle(center: moon, radius: 17)),
            Path()..addOval(
              Rect.fromCircle(center: moon.translate(8, -5), radius: 15),
            ),
          ),
          Paint()..color = const Color(0xFFFFF6D8).withValues(alpha: night),
        );
      }
    }

    // Drifting colour clouds.
    void cloud(Color colour, double x, double y, double r, double alpha) {
      final centre = Offset(x * w, y * h);
      final radius = r * w;
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: alpha),
              colour.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }

    if (!paper) {
      cloud(
        neon ? _cyan : _blue,
        0.15 + 0.12 * math.sin(a),
        0.12 + 0.05 * math.cos(a),
        0.8,
        neon ? 0.26 : 0.22 * (0.4 + 0.6 * day),
      );
      cloud(
        neon ? _magenta : warm,
        0.9 + 0.1 * math.cos(a + 1.3),
        0.38 + 0.08 * math.sin(a + 1.3),
        0.7,
        neon ? 0.30 : 0.16,
      );
      cloud(
        neon ? const Color(0xFF7A5CFF) : cool,
        0.3 + 0.14 * math.sin(a + 2.6),
        0.8 + 0.05 * math.cos(a + 2.6),
        0.8,
        neon ? 0.30 : 0.16,
      );
    }

    // Touches: recent ripples, and the finger itself while it rests.
    final touches = <({Offset at, double age})>[];
    if (live) {
      for (final r in MotionHub.ripples) {
        final age = now - r.born;
        if (age < 2.4) touches.add((at: r.at, age: age));
      }
    }
    final finger = live ? MotionHub.finger.value : null;

    // Bubbles rising the full height; they scatter away from a touch.
    final glass = neon
        ? _cyan
        : paper
        ? const Color(0xFF8D8778)
        : Color.lerp(_blue, Colors.white, night * 0.7)!;
    final fill = Paint();
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final shine = Paint();
    for (final b in _bubbles) {
      final life = (t * b.speed + b.offset) % 1.0;
      final fade = math.sin(life * math.pi);
      var at = Offset(
        (b.x + 0.035 * math.sin(a * b.wobble + b.offset * 6)) * w,
        h * (1.06 - life * 1.15),
      );
      Offset push(Offset from, double strength) {
        final d = at - from;
        final dist = math.max(d.distance, 1.0);
        return d / dist * strength * math.exp(-dist / 95);
      }

      if (finger != null) at += push(finger, 46);
      for (final touch in touches) {
        at += push(touch.at, 60 * math.exp(-touch.age * 1.6));
      }
      final r = b.radius * (0.7 + 0.3 * life);
      fill.color = glass.withValues(alpha: 0.07 * fade);
      ring.color = glass.withValues(alpha: 0.30 * fade);
      shine.color = Colors.white.withValues(alpha: 0.9 * fade);
      canvas.drawCircle(at, r, fill);
      canvas.drawCircle(at, r, ring);
      canvas.drawCircle(at.translate(-r * 0.35, -r * 0.35), r * 0.22, shine);
    }

    if (weather) {
      _paintFireflies(canvas, size, a, night, neon);
      _paintRain(canvas, size, now, paper);
    }

    // Rings spreading across the sky from each touch.
    final ripple = Paint()..style = PaintingStyle.stroke;
    for (final touch in touches) {
      if (touch.age > 1.1) continue;
      final k = touch.age / 1.1;
      for (var i = 0; i < 2; i++) {
        final kk = (k - i * 0.18).clamp(0.0, 1.0);
        if (kk <= 0) continue;
        ripple
          ..strokeWidth = 2.2 * (1 - kk) + 0.4
          ..color = (neon ? _cyan : glass).withValues(alpha: 0.5 * (1 - kk));
        canvas.drawCircle(
          touch.at,
          10 + 130 * Curves.easeOut.transform(kk),
          ripple,
        );
      }
    }

    // Water.
    final lv = level.clamp(0.0, 1.0);
    if (lv < 0.004) return;
    final top = h * (1 - lv);
    final slosh = ((target - level).abs() * h * 0.6).clamp(0.0, 16.0);
    // Tilting the phone leans the surface, like water in a real glass.
    final slope = live ? (MotionHub.tilt.value * 0.32).clamp(-0.3, 0.3) : 0.0;

    final fs = shader;
    if (fs != null) {
      fs
        ..setFloat(0, w)
        ..setFloat(1, h)
        ..setFloat(2, live || clock.isAnimating ? now : 0)
        ..setFloat(3, top)
        ..setFloat(4, slope)
        ..setFloat(5, night)
        ..setFloat(6, look.index.toDouble())
        ..setFloat(7, slosh);
      for (var i = 0; i < 4; i++) {
        final touch = i < touches.length ? touches[i] : null;
        fs
          ..setFloat(8 + i * 3, touch?.at.dx ?? 0)
          ..setFloat(9 + i * 3, touch?.at.dy ?? 0)
          ..setFloat(10 + i * 3, touch?.age ?? -1);
      }
      canvas.drawRect(
        Rect.fromLTRB(0, math.max(0, top - 40), w, h),
        Paint()..shader = fs,
      );
      return;
    }

    // No shader (tests, or it failed to compile): two plain waves.
    Path wave(double y, double amp, double cycles, double phase) {
      final path = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w + 6; x += 6) {
        path.lineTo(
          x,
          y -
              slope * (x - w / 2) +
              amp * math.sin(x / w * 2 * math.pi * cycles + phase) +
              amp * 0.4 * math.sin(x / w * 2 * math.pi * cycles * 2.3 - phase),
        );
      }
      return path
        ..lineTo(w, h)
        ..close();
    }

    final shallow = neon
        ? _cyan
        : paper
        ? const Color(0xFFA9C2D6)
        : const Color(0xFF6DB4F5);
    final deep = neon
        ? const Color(0xFF4D1AB3)
        : paper
        ? const Color(0xFF7391B3)
        : _blue;
    canvas.drawPath(
      wave(top - 5, 6 + slosh, 1.2, a + 1.7),
      Paint()
        ..color = Color.lerp(
          shallow,
          Colors.white,
          0.3,
        )!.withValues(alpha: 0.40),
    );
    final front = wave(top, 5 + slosh, 1.6, -a * 2);
    final pool = Rect.fromLTRB(0, top - 24, w, h);
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            shallow.withValues(alpha: 0.55),
            deep.withValues(alpha: 0.72),
          ],
        ).createShader(pool),
    );
    canvas.save();
    canvas.clipPath(front);
    canvas.drawPath(
      wave(top + 3, 5 + slosh, 1.6, -a * 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
  }

  /// Fireflies drift about after dark, each pulsing at its own pace.
  void _paintFireflies(
    Canvas canvas,
    Size size,
    double a,
    double night,
    bool neon,
  ) {
    if (night < 0.4) return;
    final glow = Paint();
    for (var i = 0; i < 9; i++) {
      final x =
          (0.12 +
              0.76 * ((i * 0.37) % 1.0) +
              0.07 * math.sin(a * (1 + i % 3) + i * 2.1)) *
          size.width;
      final y =
          (0.22 +
              0.5 * ((i * 0.61) % 1.0) +
              0.05 * math.cos(a * (2 + i % 2) + i * 1.3)) *
          size.height;
      final pulse = math.max(0.0, math.sin(a * (3 + i % 4) + i * 1.9));
      final colour = neon ? _magenta : const Color(0xFFE9FF8A);
      final at = Offset(x, y);
      glow.shader = RadialGradient(
        colors: [
          colour.withValues(alpha: 0.75 * pulse * night),
          colour.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: at, radius: 11));
      canvas.drawCircle(at, 11, glow);
      canvas.drawCircle(
        at,
        1.5,
        Paint()..color = Colors.white.withValues(alpha: pulse * night),
      );
    }
  }

  /// A light shower passes through for a few seconds every minute or so.
  void _paintRain(Canvas canvas, Size size, double now, bool paper) {
    const every = 70.0;
    const lasts = 9.0;
    final into = (now + 48) % every; // first shower ~20 s after launch
    if (into > lasts) return;
    final strength = math.sin(into / lasts * math.pi);
    final line = Paint()
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 46; i++) {
      final speed = 1.3 + (i % 5) * 0.22;
      final life = (now * speed + i * 0.173) % 1.0;
      final x = ((i * 0.618) % 1.0) * size.width * 1.15 - life * 30;
      final y = life * size.height * 0.92;
      line.color = (paper ? const Color(0xFF7A8FA6) : const Color(0xFF9CCBF7))
          .withValues(alpha: 0.55 * strength * (1 - life * 0.5));
      canvas.drawLine(Offset(x, y), Offset(x - 4, y + 15), line);
    }
  }

  @override
  bool shouldRepaint(_LivingPainter old) =>
      old.sky.top != sky.top ||
      old.look != look ||
      old.live != live ||
      old.weather != weather ||
      old.level != level ||
      old.target != target ||
      old.warm != warm ||
      old.cool != cool;
}

/// A liquid glass panel. Where the renderer supports it, a shader bends and
/// softens whatever is behind the panel and runs a light around its rim;
/// elsewhere it falls back to a plain frosted blur.
class GlassPanel extends StatefulWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.look = AppLook.sky,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final AppLook look;

  @override
  State<GlassPanel> createState() => _GlassPanelState();
}

class _GlassPanelState extends State<GlassPanel>
    with SingleTickerProviderStateMixin {
  ui.FragmentShader? _shader;
  Ticker? _ticker;
  Rect _rect = Rect.zero;
  Size _screen = Size.zero;

  bool get _liquid => _shader != null && widget.look != AppLook.paper;

  @override
  void initState() {
    super.initState();
    final program = MotionHub.glass;
    if (program != null && ui.ImageFilter.isShaderFilterSupported) {
      _shader = program.fragmentShader();
      // The shader works in screen coordinates, so follow the panel as it
      // moves and keep the rim light travelling.
      _ticker = createTicker(_track)..start();
    }
  }

  void _track(Duration _) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final screen = MediaQuery.sizeOf(context);
    setState(() {
      _rect = rect;
      _screen = screen;
    });
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = widget.look;
    final shape = BorderRadius.circular(widget.radius);
    final neon = look == AppLook.neon;
    final paper = look == AppLook.paper;
    final liquid = _liquid && !_rect.isEmpty;

    ui.ImageFilter filter;
    if (liquid) {
      final tint = neon ? const Color(0xFF160E3A) : Colors.white;
      _shader!
        ..setFloat(2, _screen.width)
        ..setFloat(3, _screen.height)
        ..setFloat(4, _rect.left)
        ..setFloat(5, _rect.top)
        ..setFloat(6, _rect.right)
        ..setFloat(7, _rect.bottom)
        ..setFloat(8, widget.radius)
        ..setFloat(9, tint.r)
        ..setFloat(10, tint.g)
        ..setFloat(11, tint.b)
        ..setFloat(12, neon ? 0.55 : 0.6)
        ..setFloat(13, MotionHub.now);
      filter = ui.ImageFilter.shader(_shader!);
    } else {
      filter = ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14);
    }

    final fill = paper
        ? const [Color(0xFFFFFFFF), Color(0xFFFFFFFF)]
        : neon
        ? (liquid
              ? const [Color(0x14FFFFFF), Color(0x00FFFFFF)]
              : const [Color(0xB3160E3A), Color(0x99160E3A)])
        : (liquid
              ? const [Color(0x40FFFFFF), Color(0x0DFFFFFF)]
              : const [Color(0xD9FFFFFF), Color(0x99FFFFFF)]);
    final border = paper
        ? const Color(0xFFE4DCCB)
        : neon
        ? const Color(0xFF22E1FF).withValues(alpha: 0.7)
        : const Color(0xE6FFFFFF);

    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fill,
        ),
        border: Border.all(color: border, width: 1.5),
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [
          BoxShadow(
            color: neon
                ? const Color(0x5522E1FF)
                : paper
                ? const Color(0x14000000)
                : const Color(0x1F378ADD),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: paper ? body : BackdropFilter(filter: filter, child: body),
      ),
    );
  }
}

/// A little 3D glass water drop: blue when filled, clear when empty.
class GlassDroplet extends StatelessWidget {
  const GlassDroplet({super.key, required this.filled, this.size = 26});

  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _DropletPainter(filled));
}

class _DropletPainter extends CustomPainter {
  const _DropletPainter(this.filled);

  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w * 0.36;
    final cy = h * 0.62;
    final path = Path()
      ..moveTo(w / 2, h * 0.02)
      ..cubicTo(w / 2 + r * 0.35, h * 0.24, w / 2 + r, h * 0.40, w / 2 + r, cy)
      ..arcToPoint(Offset(w / 2 - r, cy), radius: Radius.circular(r))
      ..cubicTo(
        w / 2 - r,
        h * 0.40,
        w / 2 - r * 0.35,
        h * 0.24,
        w / 2,
        h * 0.02,
      )
      ..close();
    final bounds = path.getBounds();

    if (filled) {
      canvas.drawPath(
        path.shift(const Offset(0, 2)),
        Paint()
          ..color = const Color(0x59378ADD)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: filled
              ? const [Color(0xFF8ECBFB), Color(0xFF378ADD), Color(0xFF1F63B0)]
              : const [Color(0xFFF4F3EF), Color(0xFFDDDBD3), Color(0xFFC9C7BE)],
        ).createShader(bounds),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: filled ? 0.55 : 0.9),
    );
    // Highlights.
    canvas.save();
    canvas.translate(w / 2 - r * 0.42, cy - r * 0.25);
    canvas.rotate(0.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.36, height: r * 0.8),
      Paint()..color = Colors.white.withValues(alpha: filled ? 0.75 : 0.95),
    );
    canvas.restore();
    canvas.drawCircle(
      Offset(w / 2 + r * 0.35, cy + r * 0.4),
      r * 0.13,
      Paint()..color = Colors.white.withValues(alpha: filled ? 0.45 : 0.7),
    );
  }

  @override
  bool shouldRepaint(_DropletPainter old) => old.filled != filled;
}

/// The body of a bottom sheet in the app's glass style: rounded top, the
/// living sky with bubbles behind, and a drag handle.
class SheetBackdrop extends StatelessWidget {
  const SheetBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Stack(
        children: [
          const Positioned.fill(
            child: LivingBackground(level: 0.07, interactive: false),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 14),
                width: 40,
                height: 5,
                decoration: ShapeDecoration(
                  color: const Color(0xFF378ADD).withValues(alpha: 0.28),
                  shape: const StadiumBorder(),
                ),
              ),
              Flexible(child: child),
            ],
          ),
        ],
      ),
    );
  }
}
