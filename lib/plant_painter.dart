import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

enum LeafShape { pointed, round, slim, heart, paddle, needle }

/// How the petals are drawn.
enum FlowerShape { round, pointed, doubled, tulip }

/// The look of one plant variety: its name, leaves, flower and pot.
class PlantStyle {
  const PlantStyle({
    required this.name,
    required this.leaf,
    required this.stem,
    required this.leafShape,
    required this.petal,
    required this.flowerCentre,
    required this.seed,
    required this.potBody,
    required this.potRim,
    this.flowerShape = FlowerShape.round,
    this.petalCount = 5,
    this.petalWidth = 14,
    this.petalHeight = 14,
    this.petalDistance = 8,
    this.centreRadius = 5,
  });

  final String name;
  final Color leaf;
  final Color stem;
  final LeafShape leafShape;
  final Color petal;
  final Color flowerCentre;

  /// Seeds in the flower centre, and every other burst dot.
  final Color seed;
  final Color potBody;
  final Color potRim;
  final FlowerShape flowerShape;
  final int petalCount;
  final double petalWidth;
  final double petalHeight;
  final double petalDistance;
  final double centreRadius;

  /// The original plant from the spec.
  static const fern = PlantStyle(
    name: 'Fern',
    leaf: Color(0xFF639922),
    stem: Color(0xFF3B6D11),
    leafShape: LeafShape.pointed,
    petal: Color(0xFFD4537E),
    flowerCentre: Color(0xFFFAC775),
    seed: Color(0xFFEF9F27),
    potBody: Color(0xFFD85A30),
    potRim: Color(0xFF993C1D),
  );

  /// A sunflower: broad leaves, a ring of yellow petals, a blue pot.
  static const sunny = PlantStyle(
    name: 'Sunny',
    leaf: Color(0xFF4F9A3A),
    stem: Color(0xFF2F6B22),
    leafShape: LeafShape.round,
    petal: Color(0xFFF4B321),
    flowerCentre: Color(0xFF8A5324),
    seed: Color(0xFF5E3615),
    potBody: Color(0xFF4F86C6),
    potRim: Color(0xFF2F5F9A),
    petalCount: 12,
    petalWidth: 7,
    petalHeight: 13,
    petalDistance: 9.5,
    centreRadius: 6.5,
  );

  /// A rose: deep green leaves, full red petals, a cream pot.
  static const rosie = PlantStyle(
    name: 'Rosie',
    leaf: Color(0xFF3E8F5A),
    stem: Color(0xFF256B3E),
    leafShape: LeafShape.pointed,
    petal: Color(0xFFE2474F),
    flowerCentre: Color(0xFFFFD86B),
    seed: Color(0xFFF08A2B),
    potBody: Color(0xFFE9DDC8),
    potRim: Color(0xFFC8B596),
    petalCount: 6,
    petalWidth: 13,
    petalHeight: 14,
    petalDistance: 6.5,
    centreRadius: 3.5,
  );

  /// Lavender: slim silvery leaves, small violet petals, a plum pot.
  static const violet = PlantStyle(
    name: 'Violet',
    leaf: Color(0xFF6FA88C),
    stem: Color(0xFF3F7A60),
    leafShape: LeafShape.slim,
    petal: Color(0xFF8E6BD8),
    flowerCentre: Color(0xFFFFE08A),
    seed: Color(0xFFE9A93A),
    potBody: Color(0xFF6A5A8C),
    potRim: Color(0xFF4A3D68),
    petalCount: 8,
    petalWidth: 8,
    petalHeight: 13,
    petalDistance: 8,
    centreRadius: 4,
  );

  /// A tulip: paddle leaves, a cupped orange flower, a teal pot.
  static const tula = PlantStyle(
    name: 'Tula',
    leaf: Color(0xFF58A55C),
    stem: Color(0xFF357A3C),
    leafShape: LeafShape.paddle,
    petal: Color(0xFFF26A3D),
    flowerCentre: Color(0xFFFFD27A),
    seed: Color(0xFFF7A93B),
    potBody: Color(0xFF3FA7A0),
    potRim: Color(0xFF2A7C77),
    flowerShape: FlowerShape.tulip,
    petalCount: 3,
    petalWidth: 12,
    petalHeight: 19,
  );

  /// A lily: needle leaves and six pointed pink petals, a mustard pot.
  static const lily = PlantStyle(
    name: 'Lily',
    leaf: Color(0xFF5E9F6E),
    stem: Color(0xFF3A7550),
    leafShape: LeafShape.needle,
    petal: Color(0xFFF58FB4),
    flowerCentre: Color(0xFFFFE27A),
    seed: Color(0xFFD9822B),
    potBody: Color(0xFFE6B646),
    potRim: Color(0xFFB98A24),
    flowerShape: FlowerShape.pointed,
    petalCount: 6,
    petalWidth: 9,
    petalHeight: 17,
    centreRadius: 3.5,
  );

  /// A dahlia: heart leaves and two rings of magenta petals, a slate pot.
  static const dahlia = PlantStyle(
    name: 'Dahlia',
    leaf: Color(0xFF2F8A57),
    stem: Color(0xFF1F6540),
    leafShape: LeafShape.heart,
    petal: Color(0xFFC6409C),
    flowerCentre: Color(0xFFFFD35C),
    seed: Color(0xFFE08A2E),
    potBody: Color(0xFF55607A),
    potRim: Color(0xFF3A4359),
    flowerShape: FlowerShape.doubled,
    petalCount: 10,
    petalWidth: 7.5,
    petalHeight: 13,
    petalDistance: 9.5,
    centreRadius: 3.5,
  );

  /// A daisy: small round leaves and a ring of white petals, a pink pot.
  static const daisy = PlantStyle(
    name: 'Daisy',
    leaf: Color(0xFF74AE3E),
    stem: Color(0xFF4C8226),
    leafShape: LeafShape.round,
    petal: Color(0xFFFFFFFF),
    flowerCentre: Color(0xFFF7C531),
    seed: Color(0xFFE39A1C),
    potBody: Color(0xFFE88FA8),
    potRim: Color(0xFFC0627E),
    petalCount: 14,
    petalWidth: 5.5,
    petalHeight: 13,
    petalDistance: 10,
    centreRadius: 5.5,
  );

  static const all = [fern, sunny, rosie, violet, tula, lily, dahlia, daisy];
}

/// Everything the painter needs for one frame.
class PlantPose {
  const PlantPose({
    required this.stemLength,
    required this.leafScales,
    required this.droop,
    required this.colorWilt,
    required this.tilt,
    required this.flowerScale,
    required this.flowerRotation,
    this.sway = 0,
    this.style = PlantStyle.fern,
    this.canScale = 0,
    this.canPour = 0,
    this.canHint = false,
    this.drop,
    this.ripple,
    this.burst,
    this.grow,
    this.ambient,
    this.bloom,
    this.flickLeaf,
    this.flick,
    this.visitors = false,
    this.gaze = Offset.zero,
    this.dew = false,
    this.halo,
  });

  /// Visible stem length in canvas px, measured up from (100, 150).
  final double stemLength;

  /// Scale of each of the 8 leaves, 0 = hidden, 1 = full size.
  final List<double> leafScales;

  /// 0 = healthy leaf angle, 1 = drooping. May overshoot slightly.
  final double droop;

  /// 0 = healthy colours, 1 = wilted colours.
  final double colorWilt;

  /// Rotation of the whole plant around (100, 150), in radians.
  final double tilt;

  final double flowerScale;
  final double flowerRotation;

  /// Which plant variety to draw.
  final PlantStyle style;

  /// Size of the watering can, 0 = hidden, 1 = shown.
  final double canScale;

  /// The can's pour timeline, 0 to 1: swing over, tip and pour, swing back.
  final double canPour;

  /// Pulse a ring around the can to invite the first tap.
  final bool canHint;

  /// Where the sway is in its swing, -1 to 1. Leaves trail behind it.
  final double sway;

  /// Linear progress (0 to 1) of the transient effects, or null when idle.
  final double? drop;
  final double? ripple;
  final double? burst;

  /// Progress of the bounce that follows a new leaf, or null when idle.
  final double? grow;

  /// Looping 0 to 1 clock for the floating motes, or null when motion is off.
  final double? ambient;

  /// Linear 0 to 1 progress of the flower opening petal by petal, or null
  /// to draw every petal fully open.
  final double? bloom;

  /// The leaf that was just tapped and how far through its flick it is.
  final int? flickLeaf;
  final double? flick;

  /// Whether the butterfly and the ladybird may come by.
  final bool visitors;

  /// Where the flower is looking, each axis -1 to 1: it turns its face
  /// towards a finger on the screen.
  final Offset gaze;

  /// Morning dew: a bead of water sits on every leaf.
  final bool dew;

  /// Overrides the colour of the halo behind the plant (dark themes).
  final Color? halo;
}

/// Draws the plant on a logical 200 x 190 canvas, scaled to fit.
class PlantPainter extends CustomPainter {
  PlantPainter({required this.pose, required Listenable repaint})
    : super(repaint: repaint);

  final PlantPose Function() pose;

  static const _white = Color(0xFFFFFFFF);
  static const _black = Color(0xFF000000);
  static const _leafWilted = Color(0xFFBA7517);
  static const _stemWilted = Color(0xFF854F0B);
  static const _halo = Color(0xFFE6F1FB);
  static const _haloWilted = Color(0xFFFAEEDA);
  static const _water = Color(0xFF378ADD);

  static const _pivot = Offset(100, 150);
  static const _flowerAt = Offset(100, 38);
  static const _haloCentre = Offset(100, 100);
  static const _healthyAngle = -25 * math.pi / 180;
  static const _wiltedAngle = 40 * math.pi / 180;

  /// Leaf outlines, drawn from the attach point at (0, 0) out along +x.
  /// The pointed leaf fills the same 32 x 14 box as a 16 x 7 ellipse.
  static final Map<LeafShape, Path> _leafPaths = {
    LeafShape.pointed: Path()
      ..moveTo(0, 0)
      ..cubicTo(5, -9.4, 21, -9.2, 32, 0)
      ..cubicTo(21, 9.2, 5, 9.4, 0, 0)
      ..close(),
    LeafShape.round: Path()
      ..moveTo(0, 0)
      ..cubicTo(1, -13, 25, -12, 29, 0)
      ..cubicTo(25, 12, 1, 13, 0, 0)
      ..close(),
    LeafShape.slim: Path()
      ..moveTo(0, 0)
      ..cubicTo(8, -6.6, 26, -5.6, 38, 0)
      ..cubicTo(26, 5.6, 8, 6.6, 0, 0)
      ..close(),
    LeafShape.heart: Path()
      ..moveTo(0, 0)
      ..cubicTo(-5, -15, 20, -15, 30, 0)
      ..cubicTo(20, 15, -5, 15, 0, 0)
      ..close(),
    LeafShape.paddle: Path()
      ..moveTo(0, 0)
      ..cubicTo(12, -2, 22, -12, 33, -4)
      ..cubicTo(36, -1.5, 36, 1.5, 33, 4)
      ..cubicTo(22, 12, 12, 2, 0, 0)
      ..close(),
    LeafShape.needle: Path()
      ..moveTo(0, 0)
      ..cubicTo(10, -3.8, 28, -3.2, 40, 0)
      ..cubicTo(28, 3.2, 10, 3.8, 0, 0)
      ..close(),
  };

  static const Map<LeafShape, Rect> _leafBoxes = {
    LeafShape.pointed: Rect.fromLTWH(0, -7, 32, 14),
    LeafShape.round: Rect.fromLTWH(0, -9.5, 29, 19),
    LeafShape.slim: Rect.fromLTWH(0, -5, 38, 10),
    LeafShape.heart: Rect.fromLTWH(-2, -11, 32, 22),
    LeafShape.paddle: Rect.fromLTWH(0, -8, 36, 16),
    LeafShape.needle: Rect.fromLTWH(0, -3, 40, 6),
  };

  static final Path _potPath = Path()
    ..moveTo(72, 158)
    ..lineTo(128, 158)
    ..lineTo(122, 186)
    ..lineTo(78, 186)
    ..close();

  static final Path _dropPath = Path()
    ..moveTo(0, -10)
    ..cubicTo(1.5, -6, 6, -2, 6, 2)
    ..arcToPoint(const Offset(-6, 2), radius: const Radius.circular(6))
    ..cubicTo(-6, -2, -1.5, -6, 0, -10)
    ..close();

  /// The leaf under [point] (in widget coordinates), or null. Used to let
  /// a tap flick a single leaf.
  static int? leafAt(Offset point, Size size, PlantPose p) {
    final scale = math.min(size.width / 200, size.height / 190);
    final c = Offset(
      (point.dx - (size.width - 200 * scale) / 2) / scale,
      (point.dy - (size.height - 190 * scale) / 2) / scale,
    );
    for (var i = p.leafScales.length - 1; i >= 0; i--) {
      if (p.leafScales[i] < 0.6) continue;
      final side = i.isEven ? -1.0 : 1.0;
      final centre = Offset(100 + side * 15, 134 - i * 12 - 7);
      if ((c - centre).distance < 12) return i;
    }
    return null;
  }

  /// A wobble that starts at 0, swings both ways and dies out by t = 1.
  static double _wobble(double t, double swings) =>
      math.sin(t * math.pi * swings) * (1 - t) * (1 - t);

  @override
  void paint(Canvas canvas, Size size) {
    final p = pose();
    final scale = math.min(size.width / 200, size.height / 190);
    final cw = p.colorWilt.clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(
      (size.width - 200 * scale) / 2,
      (size.height - 190 * scale) / 2,
    );
    canvas.scale(scale);

    _paintHalo(canvas, p, cw);
    _paintMotes(canvas, p, cw);

    // The plant itself sways and tilts around the stem base, and gives a
    // small squash-and-stretch bounce when a new leaf pops.
    final bounce = p.grow == null ? 0.0 : _wobble(p.grow!, 3);
    canvas.save();
    canvas.translate(_pivot.dx, _pivot.dy);
    canvas.rotate(p.tilt);
    canvas.scale(1 - 0.035 * bounce, 1 + 0.05 * bounce);
    canvas.translate(-_pivot.dx, -_pivot.dy);
    _paintStem(canvas, p, cw);
    _paintLeaves(canvas, p, cw);
    _paintFlower(canvas, p);
    _paintBurst(canvas, p);
    canvas.restore();

    _paintPot(canvas, p);
    _paintFallenLeaf(canvas, p);
    _paintLadybird(canvas, p, cw);
    _paintRipple(canvas, p);
    _paintStream(canvas, p);
    _paintDrop(canvas, p);
    _paintCan(canvas, p);
    _paintButterfly(canvas, p);

    canvas.restore();
  }

  void _paintHalo(Canvas canvas, PlantPose p, double cw) {
    final base = p.halo ?? Color.lerp(_halo, _haloWilted, cw)!;
    // The halo swells once as the flower bursts.
    final swell = p.burst == null ? 0.0 : math.sin(p.burst! * math.pi);
    final radius = 78.0 + 4 * swell;
    final rect = Rect.fromCircle(center: _haloCentre, radius: radius);
    canvas.drawCircle(
      _haloCentre,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 0.62,
          colors: [
            p.halo == null
                ? Color.lerp(base, _white, 0.6)!
                : base.withValues(alpha: base.a * 1.8),
            base,
          ],
        ).createShader(rect),
    );
  }

  void _paintMotes(Canvas canvas, PlantPose p, double cw) {
    final clock = p.ambient;
    if (clock == null) return;
    final strength = 1 - cw; // motes settle when the plant wilts
    if (strength <= 0.01) return;
    final paint = Paint();
    for (var i = 0; i < 9; i++) {
      // Each mote loops on its own offset, rising and drifting sideways.
      final life = (clock * (1 + i % 3) + i * 0.137) % 1.0;
      final x = 42 + (i * 53 % 116) + 6 * math.sin(life * 2 * math.pi + i);
      final y = 150 - life * 105;
      final alpha = math.sin(life * math.pi) * 0.75 * strength;
      paint.color = _white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), 1.4 + (i % 3) * 0.7, paint);
    }
  }

  void _paintStem(Canvas canvas, PlantPose p, double cw) {
    final colour = Color.lerp(p.style.stem, _stemWilted, cw)!;
    final tip = Offset(100, 150 - p.stemLength);
    canvas.drawLine(
      _pivot,
      tip,
      Paint()
        ..color = colour
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    // A thin highlight down one side gives the stem some roundness.
    canvas.drawLine(
      _pivot.translate(-0.9, 0),
      tip.translate(-0.9, 0),
      Paint()
        ..color = _white.withValues(alpha: 0.22)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintLeaves(Canvas canvas, PlantPose p, double cw) {
    final leafBox = _leafBoxes[p.style.leafShape]!;
    Paint fillFor(Color colour) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(colour, _white, 0.22)!,
          colour,
          Color.lerp(colour, _black, 0.14)!,
        ],
        stops: const [0, 0.5, 1],
      ).createShader(leafBox);
    Paint veinFor(Color colour) => Paint()
      ..color = Color.lerp(colour, _black, 0.3)!.withValues(alpha: 0.55)
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;

    // The colour change travels along the stem: when the plant revives,
    // green floods back up from the soil one leaf at a time.
    final travelling = cw > 0.001 && cw < 0.999;
    final whole = Color.lerp(p.style.leaf, _leafWilted, cw)!;
    final sharedFill = fillFor(whole);
    final sharedVein = veinFor(whole);

    final leafPath = _leafPaths[p.style.leafShape]!;
    final rest = lerpDouble(_healthyAngle, _wiltedAngle, p.droop)!;
    final alive = 1 - cw;
    final flutter = p.grow == null ? 0.0 : _wobble(p.grow!, 4);

    for (var i = 0; i < p.leafScales.length; i++) {
      final s = p.leafScales[i];
      if (s <= 0.001) continue;
      final side = i.isEven ? -1.0 : 1.0; // starts on the left
      // Leaves trail the sway a little, and shiver when a new one pops.
      final trail = 2.5 * side * p.sway * alive * (0.6 + i * 0.07);
      final shiver = 7 * flutter * (i.isEven ? 1 : -1);
      final flicked = p.flick != null && p.flickLeaf == i;
      final flick = flicked ? 26 * _wobble(p.flick!, 5) : 0.0;
      final angle = rest + (trail + shiver + flick) * math.pi / 180;

      var fill = sharedFill;
      var vein = sharedVein;
      if (travelling) {
        const k = 0.8;
        final local = (cw * (1 + k) - k * (1 - i / 7)).clamp(0.0, 1.0);
        final colour = Color.lerp(p.style.leaf, _leafWilted, local)!;
        fill = fillFor(colour);
        vein = veinFor(colour);
      }

      canvas.save();
      canvas.translate(100, 134 - i * 12);
      canvas.scale(side * s, s);
      canvas.rotate(angle);
      canvas.drawPath(leafPath, fill);
      canvas.drawLine(const Offset(2.5, 0), Offset(leafBox.right - 5, 0), vein);
      if (p.dew && !flicked && s > 0.9) {
        // Morning dew, with a glint that comes and goes.
        final at = Offset(leafBox.right * (0.45 + 0.08 * (i % 3)), -1.2);
        final glint = p.ambient == null
            ? 0.6
            : 0.5 + 0.5 * math.sin(p.ambient! * 2 * math.pi * 5 + i * 1.3);
        canvas.drawCircle(
          at,
          1.9,
          Paint()..color = _water.withValues(alpha: 0.55),
        );
        canvas.drawCircle(
          at.translate(-0.6, -0.6),
          0.7,
          Paint()..color = _white.withValues(alpha: 0.5 + 0.5 * glint),
        );
      }
      if (flicked) {
        // A bead of water rolls down the leaf and drips off the tip.
        final t = p.flick!;
        final roll = Curves.easeIn.transform(_seg(t, 0, 0.55));
        final fall = _seg(t, 0.55, 1);
        final at = Offset(
          lerpDouble(8, leafBox.right - 1, roll)!,
          -1.5 + 26 * fall * fall,
        );
        canvas.drawCircle(
          at,
          2.4 * (1 - 0.4 * fall),
          Paint()..color = _water.withValues(alpha: 0.9 * (1 - fall)),
        );
        canvas.drawCircle(
          at.translate(-0.7, -0.8),
          0.8,
          Paint()..color = _white.withValues(alpha: 0.9 * (1 - fall)),
        );
      }
      canvas.restore();
    }
  }

  void _paintFlower(Canvas canvas, PlantPose p) {
    if (p.flowerScale <= 0.001) return;
    // Once open, the flower breathes very slightly.
    final breathe = p.ambient == null
        ? 1.0
        : 1 + 0.03 * math.sin(p.ambient! * 6 * math.pi);
    final st = p.style;
    final w = st.petalWidth;
    final h = st.petalHeight;
    final pointed =
        st.flowerShape == FlowerShape.pointed ||
        st.flowerShape == FlowerShape.tulip;
    // Round petals are ovals centred on the ring; pointed ones grow from
    // their base at (0, 0) up to (0, -h).
    final petalRect = pointed
        ? Rect.fromLTRB(-w / 2, -h, w / 2, 0)
        : Rect.fromCenter(center: Offset.zero, width: w, height: h);
    Paint shaded(Color colour) => Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, 0.5),
        radius: 0.95,
        colors: [Color.lerp(colour, _black, 0.1)!, colour, _lighten(colour)],
        stops: const [0, 0.55, 1],
      ).createShader(petalRect);
    final petal = shaded(st.petal);
    final pointedPath = Path()
      ..moveTo(0, 0)
      ..cubicTo(-w * 0.75, -h * 0.35, -w * 0.5, -h * 0.8, 0, -h)
      ..cubicTo(w * 0.5, -h * 0.8, w * 0.75, -h * 0.35, 0, 0)
      ..close();

    // With a bloom in progress the bud swells first, then each petal
    // unfurls in turn around the ring.
    final total = st.flowerShape == FlowerShape.doubled
        ? st.petalCount * 2
        : st.petalCount;
    double open(int index) {
      final b = p.bloom;
      if (b == null || b >= 1) return 1;
      final start = 0.22 + 0.5 * index / total;
      return Curves.easeOutBack.transform(_seg(b, start, start + 0.26));
    }

    void ring(int count, double distance, Paint paint, double turn, int first) {
      for (var k = 0; k < count; k++) {
        final o = open(first + k);
        if (o <= 0.001) continue;
        canvas.save();
        canvas.rotate(turn + k * 2 * math.pi / count);
        canvas.translate(0, -distance * o);
        canvas.scale(o);
        canvas.drawOval(petalRect, paint);
        canvas.restore();
      }
    }

    canvas.save();
    // The flower turns its face towards the finger: the head shifts, leans
    // and narrows a touch, and the centre slides further than the petals.
    final look = p.gaze;
    canvas.translate(
      _flowerAt.dx + look.dx * 3.5,
      _flowerAt.dy + look.dy * 2.5,
    );
    canvas.rotate(p.flowerRotation + look.dx * 0.22);
    canvas.scale(
      p.flowerScale * breathe * (1 - 0.07 * look.dx.abs()),
      p.flowerScale * breathe * (1 - 0.05 * look.dy.abs()),
    );
    var showCentre = true;
    switch (st.flowerShape) {
      case FlowerShape.round:
        ring(st.petalCount, st.petalDistance, petal, 0, 0);
      case FlowerShape.doubled:
        ring(st.petalCount, st.petalDistance, petal, 0, 0);
        canvas.save();
        canvas.scale(0.62);
        ring(
          st.petalCount,
          st.petalDistance,
          shaded(_lighten(st.petal)),
          math.pi / st.petalCount,
          st.petalCount,
        );
        canvas.restore();
      case FlowerShape.pointed:
        for (var k = 0; k < st.petalCount; k++) {
          canvas.save();
          canvas.rotate(k * 2 * math.pi / st.petalCount);
          canvas.scale(open(k));
          canvas.drawPath(pointedPath, petal);
          canvas.restore();
        }
      case FlowerShape.tulip:
        // A cup: two outer petals leaning out, one in front.
        showCentre = false;
        canvas.translate(0, 9);
        final back = shaded(Color.lerp(st.petal, _black, 0.12)!);
        var k = 0;
        for (final lean in const [-0.42, 0.42]) {
          final o = open(k++);
          canvas.save();
          // Closed, the outer petals stand upright; they lean out to open.
          canvas.rotate(lean * o);
          canvas.scale(0.75 + 0.25 * o, 1);
          canvas.drawPath(pointedPath, back);
          canvas.restore();
        }
        canvas.save();
        canvas.scale(1, 0.8 + 0.2 * open(2));
        canvas.drawPath(pointedPath, petal);
        canvas.restore();
    }
    if (showCentre) {
      canvas.translate(look.dx * 1.8, look.dy * 1.5);
      canvas.drawCircle(
        Offset.zero,
        st.centreRadius,
        Paint()..color = st.flowerCentre,
      );
      final seed = Paint()..color = st.seed;
      for (var k = 0; k < 5; k++) {
        final a = k * 2 * math.pi / 5 + 0.3;
        canvas.drawCircle(
          Offset(math.cos(a), math.sin(a)) * (st.centreRadius * 0.52),
          0.8,
          seed,
        );
      }
    }
    canvas.restore();
  }

  static Color _lighten(Color c) => Color.lerp(c, _white, 0.28)!;

  void _paintBurst(Canvas canvas, PlantPose p) {
    final t = p.burst;
    if (t == null) return;
    final e = Curves.easeOut.transform(t);
    final opacity = 1 - t;

    // A soft ring races out ahead of the dots.
    canvas.drawCircle(
      _flowerAt,
      10 + 46 * e,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - e) + 0.5
        ..color = p.style.petal.withValues(alpha: 0.35 * opacity),
    );

    final distance = 48 * e;
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      canvas.drawCircle(
        _flowerAt + Offset(math.cos(a), math.sin(a)) * distance,
        3,
        Paint()
          ..color = (k.isEven ? p.style.petal : p.style.seed).withValues(
            alpha: opacity,
          ),
      );
    }
  }

  void _paintPot(Canvas canvas, PlantPose p) {
    // Soft contact shadow.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 186.5), width: 62, height: 7),
      Paint()
        ..color = _black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // The pot dips a touch when the drop lands.
    final dip = p.ripple == null ? 0.0 : _wobble(p.ripple!, 3);
    canvas.save();
    canvas.translate(100, 186);
    canvas.scale(1 + 0.03 * dip, 1 - 0.045 * dip);
    canvas.translate(-100, -186);

    const bodyRect = Rect.fromLTRB(72, 158, 128, 186);
    canvas.drawPath(
      _potPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(p.style.potBody, _white, 0.2)!,
            p.style.potBody,
            Color.lerp(p.style.potBody, _black, 0.16)!,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(bodyRect),
    );
    // Shade just under the rim.
    canvas.drawRect(
      const Rect.fromLTRB(72, 158, 128, 161.5),
      Paint()..color = _black.withValues(alpha: 0.13),
    );
    // Glaze highlight.
    canvas.drawLine(
      const Offset(80.5, 164),
      const Offset(83.5, 180),
      Paint()
        ..color = _white.withValues(alpha: 0.28)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    const rimRect = Rect.fromLTWH(66, 148, 68, 10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rimRect, const Radius.circular(3)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(p.style.potRim, _white, 0.22)!,
            p.style.potRim,
            Color.lerp(p.style.potRim, _black, 0.18)!,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rimRect),
    );
    canvas.drawLine(
      const Offset(70, 150.2),
      const Offset(130, 150.2),
      Paint()
        ..color = _white.withValues(alpha: 0.2)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  void _paintRipple(Canvas canvas, PlantPose p) {
    final t = p.ripple;
    if (t == null) return;
    final e = Curves.easeOut.transform(t);
    final s = lerpDouble(0.2, 1, e)!;
    canvas.drawOval(
      Rect.fromCenter(center: _pivot, width: 68 * s, height: 16 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _water.withValues(alpha: lerpDouble(0.7, 0, e)!),
    );

    // Splash: five beads arc up off the rim and fall back.
    final bead = Paint()..color = _water.withValues(alpha: (1 - t) * 0.9);
    for (var i = 0; i < 5; i++) {
      final spread = (i - 2) * 9.0; // horizontal reach of each bead
      final lift = 22.0 - (i - 2).abs() * 4;
      final x = 100 + spread * e * 1.6;
      final y = 148 - lift * 4 * t * (1 - t) + 6 * t * t;
      canvas.drawCircle(Offset(x, y), 2.1 * (1 - 0.5 * t), bead);
    }
  }

  void _paintDrop(Canvas canvas, PlantPose p) {
    final t = p.drop;
    // With the can on screen the stream below carries the water instead.
    if (t == null || p.canScale > 0.5) return;
    final fall = Curves.easeIn.transform(t);
    // With the can on screen the drop leaves its spout, not the canvas top.
    final y = lerpDouble(p.canScale > 0.5 ? 27 : 10, 148, fall)!;
    final opacity = t < 0.85 ? 1.0 : (1 - t) / 0.15;

    canvas.save();
    canvas.translate(100, y);
    canvas.scale(1 - 0.12 * fall, 1 + 0.3 * fall); // stretches as it speeds up
    canvas.drawPath(
      _dropPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(_water, _white, 0.35)!.withValues(alpha: opacity),
            _water.withValues(alpha: opacity),
          ],
        ).createShader(const Rect.fromLTRB(-6, -10, 6, 8)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-2.2, 1.5), width: 2.2, height: 4),
      Paint()..color = _white.withValues(alpha: 0.65 * opacity),
    );
    canvas.restore();
  }

  /// Where the can is on its swing: 1 = over the plant, tipped.
  static double _canOverAmount(double t) {
    const ease = Curves.easeInOutCubic;
    return ease.transform(_seg(t, 0, 0.27)) - ease.transform(_seg(t, 0.68, 1));
  }

  /// A stream of water from the tipped can down to the soil, splashing
  /// where it lands and beading off the leaves it passes.
  void _paintStream(Canvas canvas, PlantPose p) {
    if (p.canScale <= 0.5) return;
    final t = p.canPour;
    if (t <= 0.27 || t >= 0.8) return;
    final over = _canOverAmount(t);
    final angle = lerpDouble(7, -32, over)! * math.pi / 180;
    final at = Offset.lerp(_canRest, _canOver, over)!;
    final tip =
        at +
        Offset(
          _spoutTip.dx * math.cos(angle) - _spoutTip.dy * math.sin(angle),
          _spoutTip.dx * math.sin(angle) + _spoutTip.dy * math.cos(angle),
        );
    const ground = 148.0;
    final stemTop = 150 - p.stemLength;
    // The water lands on the top of the plant if it has grown that tall.
    final landing = math.max(tip.dy + 6, math.min(ground, stemTop - 2));
    final head = Curves.easeIn.transform(_seg(t, 0.27, 0.42));
    final tail = Curves.easeIn.transform(_seg(t, 0.62, 0.76));
    final yHead = lerpDouble(tip.dy, landing, head)!;
    final yTail = lerpDouble(tip.dy, landing, tail)!;
    final phase = t * 60;

    if (yHead - yTail > 0.5) {
      Path strand(double offset, double wiggle) {
        final path = Path()..moveTo(tip.dx + offset, yTail);
        for (var y = yTail; y <= yHead; y += 3) {
          final fall = (y - tip.dy) / (landing - tip.dy);
          path.lineTo(
            lerpDouble(tip.dx, 100, fall * fall)! +
                offset * (1 + fall) +
                wiggle * math.sin(y * 0.22 - phase) * fall,
            y,
          );
        }
        return path;
      }

      final body = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.4
        ..color = _water.withValues(alpha: 0.85);
      canvas.drawPath(strand(0, 1.1), body);
      canvas.drawPath(
        strand(-1.6, 1.6),
        body
          ..strokeWidth = 1.3
          ..color = Color.lerp(_water, _white, 0.35)!.withValues(alpha: 0.8),
      );
      canvas.drawPath(
        strand(1.7, 1.4),
        body..color = _water.withValues(alpha: 0.6),
      );
      canvas.drawPath(
        strand(-0.5, 1.1),
        body
          ..strokeWidth = 0.9
          ..color = _white.withValues(alpha: 0.7),
      );
    }

    // Splash where the stream is landing.
    final landed = _seg(t, 0.42, 0.45) - _seg(t, 0.74, 0.8);
    if (landed > 0.01) {
      final bead = Paint();
      for (var k = 0; k < 8; k++) {
        final life = (t * 9 + k / 8) % 1.0;
        final dir = (k.isEven ? 1 : -1) * (0.5 + (k % 4) * 0.28);
        bead.color = _water.withValues(alpha: landed * (1 - life) * 0.9);
        canvas.drawCircle(
          Offset(
            100 + dir * 16 * life,
            landing -
                16 * 4 * life * (1 - life) * (0.6 + (k % 3) * 0.2) +
                4 * life,
          ),
          1.9 - 0.9 * life,
          bead,
        );
      }
      // Water running off the leaves on its way down.
      for (var i = 0; i < p.leafScales.length; i++) {
        if (p.leafScales[i] < 0.6) continue;
        final side = i.isEven ? -1.0 : 1.0;
        final life = (t * 6 + i * 0.37) % 1.0;
        final from = Offset(100 + side * 26, 134 - i * 12 - 11);
        bead.color = _water.withValues(alpha: landed * (1 - life) * 0.75);
        canvas.drawCircle(
          from + Offset(side * 5 * life, 20 * life * life),
          1.5,
          bead,
        );
      }
    }
  }

  /// One leaf lets go when the plant wilts and lies beside the pot until
  /// the plant is revived.
  void _paintFallenLeaf(Canvas canvas, PlantPose p) {
    final d = p.droop.clamp(0.0, 1.0);
    if (d <= 0.02) return;
    final fall = Curves.easeIn.transform(d);
    final from = Offset(108, 150 - p.stemLength + 8);
    const rest = Offset(143, 184);
    final at = Offset(
      lerpDouble(from.dx, rest.dx, d)! +
          9 * math.sin(d * math.pi * 3) * (1 - d),
      lerpDouble(from.dy, rest.dy, fall)!,
    );
    final box = _leafBoxes[p.style.leafShape]!;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(2.6 * (1 - d) + 0.25);
    canvas.scale(0.72 * _seg(d, 0, 0.15));
    canvas.translate(-box.center.dx, 0);
    canvas.drawPath(
      _leafPaths[p.style.leafShape]!,
      Paint()..color = Color.lerp(p.style.leaf, _leafWilted, _seg(d, 0, 0.5))!,
    );
    canvas.drawLine(
      const Offset(2.5, 0),
      Offset(box.right - 5, 0),
      Paint()
        ..color = _stemWilted.withValues(alpha: 0.6)
        ..strokeWidth = 0.8,
    );
    canvas.restore();
  }

  /// A ladybird that wanders along the rim of the pot now and then.
  void _paintLadybird(Canvas canvas, PlantPose p, double cw) {
    final clock = p.ambient;
    if (!p.visitors || clock == null || cw > 0.3) return;
    final walk = _seg(clock, 0.12, 0.46);
    if (walk <= 0 || walk >= 1) return;
    final fade = math.min(1.0, math.min(walk, 1 - walk) * 12);
    // It pauses for a moment half way across.
    final eased = walk < 0.45
        ? walk / 0.45 * 0.5
        : walk < 0.6
        ? 0.5
        : 0.5 + (walk - 0.6) / 0.4 * 0.5;
    final x = lerpDouble(69, 131, eased)!;
    final step = math.sin(clock * 2 * math.pi * 60);
    canvas.save();
    canvas.translate(x, 147.4 + 0.25 * step);
    final legs = Paint()
      ..color = _black.withValues(alpha: 0.75 * fade)
      ..strokeWidth = 0.6
      ..strokeCap = StrokeCap.round;
    for (final lx in const [-1.8, 0.0, 1.8]) {
      canvas.drawLine(
        Offset(lx, 0),
        Offset(lx + 0.8 * step * (lx == 0 ? -1 : 1), 1.3),
        legs,
      );
    }
    canvas.drawCircle(
      const Offset(3.1, -1.2),
      1.4,
      Paint()..color = _black.withValues(alpha: 0.85 * fade),
    );
    final shell = Path()
      ..moveTo(-3.4, 0)
      ..arcToPoint(const Offset(3.4, 0), radius: const Radius.circular(3.4))
      ..close();
    canvas.drawPath(
      shell,
      Paint()..color = const Color(0xFFE5392F).withValues(alpha: fade),
    );
    final spot = Paint()..color = _black.withValues(alpha: 0.8 * fade);
    canvas.drawCircle(const Offset(-1.4, -1.5), 0.7, spot);
    canvas.drawCircle(const Offset(1.2, -1.9), 0.7, spot);
    canvas.drawCircle(const Offset(0.1, -0.7), 0.55, spot);
    canvas.drawCircle(
      const Offset(-1.2, -2.3),
      0.6,
      Paint()..color = _white.withValues(alpha: 0.5 * fade),
    );
    canvas.restore();
  }

  /// A butterfly that circles the open flower, lands on it for a while,
  /// then lifts off again.
  void _paintButterfly(Canvas canvas, PlantPose p) {
    final clock = p.ambient;
    if (!p.visitors || clock == null || p.flowerScale < 0.9) return;
    final shown = _seg(p.flowerScale, 0.9, 1) * (p.bloom ?? 1);
    if (shown <= 0.01) return;
    const smooth = Curves.easeInOut;
    final landed =
        smooth.transform(_seg(clock, 0.5, 0.6)) -
        smooth.transform(_seg(clock, 0.9, 0.98));
    final a = clock * 2 * math.pi;
    final flying = Offset(
      100 + 38 * math.sin(a * 3),
      34 + 20 * math.sin(a * 2 + 1) - 8 * math.cos(a * 5),
    );
    final perch = _flowerAt.translate(3, -6);
    final at = Offset.lerp(flying, perch, landed)!;
    final flap = lerpDouble(
      math.sin(a * 90).abs(),
      0.55 + 0.45 * math.sin(a * 16),
      landed,
    )!;
    final heading = (1 - landed) * 0.5 * math.cos(a * 3);

    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(heading);
    canvas.scale(shown * 1.35);
    final upper = Paint()
      ..color = Color.lerp(p.style.seed, _white, 0.15)!.withValues(alpha: 0.95);
    final lower = Paint()
      ..color = Color.lerp(p.style.petal, _white, 0.3)!.withValues(alpha: 0.95);
    final dot = Paint()..color = _white.withValues(alpha: 0.85);
    for (final side in const [-1.0, 1.0]) {
      canvas.save();
      canvas.scale(side * (0.25 + 0.75 * flap), 1);
      canvas.drawOval(const Rect.fromLTWH(0.4, -7.5, 8, 7.5), upper);
      canvas.drawOval(const Rect.fromLTWH(0.4, -0.8, 6, 5.5), lower);
      canvas.drawCircle(const Offset(5, -4), 1.1, dot);
      canvas.restore();
    }
    final dark = Paint()
      ..color = const Color(0xFF3A2A20)
      ..strokeWidth = 0.6
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-0.9, -5.5, 1.8, 9),
        const Radius.circular(0.9),
      ),
      dark,
    );
    canvas.drawLine(const Offset(0, -5), const Offset(-2, -9), dark);
    canvas.drawLine(const Offset(0, -5), const Offset(2, -9), dark);
    canvas.restore();
  }

  static double _seg(double t, double from, double to) =>
      ((t - from) / (to - from)).clamp(0.0, 1.0);

  static const _canRest = Offset(167, 46);
  static const _canOver = Offset(135.5, 16);
  static const _spoutTip = Offset(-35, -11.5);

  /// The watering can: it waits beside the plant, swings over the top, tips
  /// to pour, then swings back.
  void _paintCan(Canvas canvas, PlantPose p) {
    if (p.canScale <= 0.001) return;
    final t = p.canPour;
    final over = _canOverAmount(t);
    final clock = p.ambient ?? 0;
    final bob = 1.8 * math.sin(clock * 8 * math.pi) * (1 - over);
    final at = Offset.lerp(_canRest.translate(0, bob), _canOver, over)!;
    final angle = lerpDouble(7, -32, over)! * math.pi / 180;

    if (p.canHint && p.ambient != null && over < 0.01) {
      final pulse = (clock * 10) % 1.0;
      canvas.drawCircle(
        _canRest,
        (20 + 14 * pulse) * p.canScale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _water.withValues(alpha: 0.45 * (1 - pulse)),
      );
    }

    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    canvas.scale(p.canScale);

    final dark = Color.lerp(_water, _black, 0.28)!;
    // Handle.
    canvas.drawPath(
      Path()
        ..moveTo(15, -8)
        ..cubicTo(31, -12, 31, 11, 15, 8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.6
        ..strokeCap = StrokeCap.round
        ..color = dark,
    );
    // Spout and rose.
    canvas.drawPath(
      Path()
        ..moveTo(-15, 7)
        ..lineTo(-15, -1)
        ..lineTo(-32.5, -13.5)
        ..lineTo(-36, -9)
        ..close(),
      Paint()..color = dark,
    );
    canvas.save();
    canvas.translate(_spoutTip.dx, _spoutTip.dy);
    canvas.rotate(-0.95);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 11, height: 5.5),
      Paint()..color = Color.lerp(_water, _white, 0.3)!,
    );
    canvas.restore();
    // Body.
    const body = Rect.fromLTWH(-17, -12, 34, 26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(5)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(_water, _white, 0.3)!,
            _water,
            Color.lerp(_water, _black, 0.18)!,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(body),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-19, -14.5, 38, 5),
        const Radius.circular(2.5),
      ),
      Paint()..color = dark,
    );
    canvas.drawLine(
      const Offset(-11, -4),
      const Offset(-11, 8),
      Paint()
        ..color = _white.withValues(alpha: 0.35)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlantPainter oldDelegate) => true;
}
