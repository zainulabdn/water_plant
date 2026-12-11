import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'common.dart';
import 'living_background.dart';
import 'storage.dart';
import 'water_state.dart';

const _pink = Color(0xFFD4537E);

/// Opens the history and stats sheet: the last seven days as bars that grow
/// in one after another, and three counters that count up.
Future<void> showStatsSheet(
  BuildContext context, {
  required Storage storage,
  required WaterState state,
  required DateTime today,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (_) => SheetBackdrop(
      child: _StatsSheet(storage: storage, state: state, today: today),
    ),
  );
}

class _StatsSheet extends StatefulWidget {
  const _StatsSheet({
    required this.storage,
    required this.state,
    required this.today,
  });

  final Storage storage;
  final WaterState state;
  final DateTime today;

  @override
  State<_StatsSheet> createState() => _StatsSheetState();
}

class _StatsSheetState extends State<_StatsSheet>
    with TickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  /// Keeps the water in the bars gently rocking.
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _started = false;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.value = 1;
    } else {
      _clock.forward();
      _wobble.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.storage.loadHistory();
    final today = WaterState.dateOnly(widget.today);
    final days = [
      for (var back = 6; back >= 0; back--)
        DateTime(today.year, today.month, today.day - back),
    ];
    final counts = [for (final d in days) history[Storage.dayKey(d)] ?? 0];
    final weekTotal = counts.fold(0, (a, b) => a + b);
    final most = counts.reduce(math.max);
    final bestDay = most == 0 ? -1 : counts.lastIndexOf(most);
    final streak = widget.state.wilted ? 0 : widget.state.streak;
    final best = widget.storage.bestStreak > streak
        ? widget.storage.bestStreak
        : streak;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: AnimatedBuilder(
          animation: Listenable.merge([_clock, _wobble]),
          builder: (context, _) {
            final t = _clock.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Last 7 days',
                  style: TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$weekTotal glasses this week',
                  style: const TextStyle(fontSize: 14, color: secondaryText),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 170,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: _bar(
                            count: counts[i],
                            letter: _letters[days[i].weekday - 1],
                            isToday: i == 6,
                            best: i == bestDay,
                            index: i,
                            grow: Curves.easeOutBack.transform(
                              seg(t, i * 0.07, i * 0.07 + 0.5),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _tile('Streak', streak, 'days', seg(t, 0.25, 0.9)),
                    const SizedBox(width: 10),
                    _tile('Best', best, 'days', seg(t, 0.32, 0.95)),
                    const SizedBox(width: 10),
                    _tile(
                      'Total',
                      widget.storage.totalGlasses,
                      'glasses',
                      seg(t, 0.4, 1),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _bar({
    required int count,
    required String letter,
    required bool isToday,
    required bool best,
    required int index,
    required double grow,
  }) {
    final full = count >= WaterState.goal;
    final fraction = (count / WaterState.goal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        children: [
          Opacity(
            opacity: grow.clamp(0.0, 1.0),
            child: SizedBox(
              height: 18,
              child: best
                  // The best day of the week wears a flower.
                  ? Transform.scale(
                      scale: grow.clamp(0.0, 1.3),
                      child: const Icon(
                        Icons.local_florist_rounded,
                        size: 17,
                        color: _pink,
                      ),
                    )
                  : Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: full ? _pink : secondaryText,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _GlassBarPainter(
                fill: (fraction * grow).clamp(0.0, 1.0),
                phase: _wobble.value * 2 * math.pi + index * 0.9,
                full: full,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isToday ? blue : Colors.transparent,
            ),
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isToday ? Colors.white : secondaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A stat tile whose number counts up and which rises into place.
  Widget _tile(String label, int value, String unit, double progress) {
    final eased = Curves.easeOutCubic.transform(progress);
    return Expanded(
      child: Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - eased)),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14378ADD),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: secondaryText),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(value * eased).round()}',
                  style: const TextStyle(
                    fontFamily: 'Fredoka',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
                Text(
                  unit,
                  style: const TextStyle(fontSize: 12, color: secondaryText),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One day's bar drawn as a drinking glass: slightly tapered, with water
/// that rocks at the surface and a shine down one side.
class _GlassBarPainter extends CustomPainter {
  const _GlassBarPainter({
    required this.fill,
    required this.phase,
    required this.full,
  });

  final double fill;
  final double phase;
  final bool full;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final taper = w * 0.12;
    final glass = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w - taper, h - 6)
      ..quadraticBezierTo(w - taper, h, w - taper - 6, h)
      ..lineTo(taper + 6, h)
      ..quadraticBezierTo(taper, h, taper, h - 6)
      ..close();
    canvas.drawPath(
      glass,
      Paint()..color = Colors.white.withValues(alpha: 0.7),
    );

    if (fill > 0.005) {
      final top = h * (1 - fill);
      final water = Path()..moveTo(0, h);
      for (var x = 0.0; x <= w; x += 2) {
        water.lineTo(x, top + 2.2 * math.sin(x / w * 2 * math.pi + phase));
      }
      water
        ..lineTo(w, h)
        ..close();
      canvas.save();
      canvas.clipPath(glass);
      canvas.drawPath(
        water,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: full
                ? const [Color(0xFFF09BB8), _pink]
                : const [Color(0xFF8ECBFB), blue],
          ).createShader(Rect.fromLTRB(0, top, w, h)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, top + 2.2 * math.sin(phase))
          ..addPolygon([
            for (var x = 0.0; x <= w; x += 2)
              Offset(
                x,
                top + 1.5 + 2.2 * math.sin(x / w * 2 * math.pi + phase),
              ),
          ], false),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.7),
      );
      canvas.restore();
    }
    // Rim and shine.
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFBCD9F5),
    );
    canvas.drawLine(
      Offset(w * 0.24, 8),
      Offset(w * 0.3, h - 12),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_GlassBarPainter old) =>
      old.fill != fill || old.phase != phase || old.full != full;
}
