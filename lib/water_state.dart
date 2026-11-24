/// The rules of the app. Plain Dart, no Flutter imports. The current date is
/// always passed in so every rule can be unit tested.
class WaterState {
  const WaterState({
    this.glasses = 0,
    this.streak = 0,
    this.lastLoggedDate,
    this.wilted = false,
  });

  static const int goal = 8;
  static const int wiltedLeaves = 3;

  /// Today's count, 0 to [goal].
  final int glasses;

  /// Consecutive days with at least one glass.
  final int streak;

  /// Last day a glass was logged (date only), or null before the first glass.
  final DateTime? lastLoggedDate;

  /// Derived by [onOpen]; never persisted.
  final bool wilted;

  bool get bloomed => !wilted && glasses >= goal;

  /// Whether "Log a glass" would change anything.
  bool get canLog => wilted || glasses < goal;

  /// Leaves the plant shows: 3 drooping ones when wilted, else one per glass.
  int get visibleLeaves => wilted ? wiltedLeaves : glasses;

  /// Day rollover check. Run on app open and on resume from background.
  WaterState onOpen(DateTime now) {
    final last = lastLoggedDate;
    if (last == null) return const WaterState();
    final gap = _daysBetween(last, now);
    if (gap <= 0) return this;
    if (gap == 1) {
      return WaterState(glasses: 0, streak: streak, lastLoggedDate: last);
    }
    return WaterState(
      glasses: 0,
      streak: 0,
      lastLoggedDate: last,
      wilted: true,
    );
  }

  /// The "Log a glass" button.
  WaterState logGlass(DateTime now) {
    final current = onOpen(now);
    final today = dateOnly(now);
    if (current.wilted) {
      return WaterState(glasses: 1, streak: 1, lastLoggedDate: today);
    }
    if (current.glasses >= goal) return current;
    final last = current.lastLoggedDate;
    final firstToday = last == null || _daysBetween(last, now) != 0;
    return WaterState(
      glasses: current.glasses + 1,
      streak: firstToday ? current.streak + 1 : current.streak,
      lastLoggedDate: today,
    );
  }

  /// Whether today has a glass that [undoGlass] can take back.
  bool canUndo(DateTime now) {
    final last = lastLoggedDate;
    return !wilted &&
        glasses > 0 &&
        last != null &&
        _daysBetween(last, now) == 0;
  }

  /// Takes back the most recent glass logged today. Removing the day's
  /// first glass also takes back the streak day it earned.
  WaterState undoGlass(DateTime now) {
    if (!canUndo(now)) return this;
    if (glasses > 1) {
      return WaterState(
        glasses: glasses - 1,
        streak: streak,
        lastLoggedDate: lastLoggedDate,
      );
    }
    final earlier = streak - 1;
    final today = dateOnly(now);
    return WaterState(
      glasses: 0,
      streak: earlier < 0 ? 0 : earlier,
      // A streak that is still running was last fed yesterday.
      lastLoggedDate: earlier > 0
          ? DateTime(today.year, today.month, today.day - 1)
          : null,
    );
  }

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Whole calendar days from [from] to [to], ignoring time of day and DST.
  static int _daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  @override
  bool operator ==(Object other) =>
      other is WaterState &&
      other.glasses == glasses &&
      other.streak == streak &&
      other.lastLoggedDate == lastLoggedDate &&
      other.wilted == wilted;

  @override
  int get hashCode => Object.hash(glasses, streak, lastLoggedDate, wilted);

  @override
  String toString() =>
      'WaterState(glasses: $glasses, streak: $streak, '
      'lastLoggedDate: $lastLoggedDate, wilted: $wilted)';
}
