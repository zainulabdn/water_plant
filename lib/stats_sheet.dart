import 'package:flutter/material.dart';

import 'common.dart';
import 'storage.dart';
import 'water_state.dart';

const _pink = Color(0xFFD4537E);
const _track = Color(0xFFEEF4FA);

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
    backgroundColor: Colors.white,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _StatsSheet(storage: storage, state: state, today: today),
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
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
    }
  }

  @override
  void dispose() {
    _clock.dispose();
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
    final streak = widget.state.wilted ? 0 : widget.state.streak;
    final best = widget.storage.bestStreak > streak
        ? widget.storage.bestStreak
        : streak;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final t = _clock.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Last 7 days',
                  style: TextStyle(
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
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: full ? _pink : secondaryText,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _track,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: (fraction * grow).clamp(0.0, 1.0),
                  widthFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: full
                            ? const [Color(0xFFE77FA3), _pink]
                            : const [Color(0xFF6FB1F0), blue],
                      ),
                    ),
                  ),
                ),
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
              color: const Color(0xFFF6F9FC),
              borderRadius: BorderRadius.circular(16),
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
