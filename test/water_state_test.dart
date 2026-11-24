import 'package:flutter_test/flutter_test.dart';
import 'package:water_plant/water_state.dart';

void main() {
  final today = DateTime(2026, 11, 15, 9, 30);
  final todayDate = DateTime(2026, 11, 15);
  final yesterday = DateTime(2026, 11, 14);
  final twoDaysAgo = DateTime(2026, 11, 13);

  group('onOpen', () {
    test('first launch: zero glasses, zero streak, not wilted', () {
      expect(const WaterState().onOpen(today), const WaterState());
    });

    test('last logged today: keeps everything', () {
      final s = WaterState(glasses: 5, streak: 3, lastLoggedDate: todayDate);
      expect(s.onOpen(today), s);
    });

    test('last logged yesterday: resets glasses, keeps streak', () {
      final s = WaterState(glasses: 5, streak: 3, lastLoggedDate: yesterday);
      expect(
        s.onOpen(today),
        WaterState(glasses: 0, streak: 3, lastLoggedDate: yesterday),
      );
    });

    test('older than yesterday: resets glasses and streak, wilted', () {
      final s = WaterState(glasses: 8, streak: 12, lastLoggedDate: twoDaysAgo);
      expect(
        s.onOpen(today),
        WaterState(
          glasses: 0,
          streak: 0,
          lastLoggedDate: twoDaysAgo,
          wilted: true,
        ),
      );
    });

    test('stays wilted when reopened again before logging', () {
      final s = WaterState(glasses: 4, streak: 2, lastLoggedDate: twoDaysAgo);
      final once = s.onOpen(today);
      // Only the three persisted fields survive a restart.
      final reloaded = WaterState(
        glasses: once.glasses,
        streak: once.streak,
        lastLoggedDate: once.lastLoggedDate,
      );
      expect(reloaded.onOpen(today).wilted, isTrue);
    });

    test('compares calendar days, not 24 hour periods', () {
      final lateLastNight = WaterState(
        glasses: 2,
        streak: 1,
        lastLoggedDate: yesterday,
      );
      final justAfterMidnight = DateTime(2026, 11, 15, 0, 1);
      final next = lateLastNight.onOpen(justAfterMidnight);
      expect(next.glasses, 0);
      expect(next.streak, 1);
      expect(next.wilted, isFalse);
    });

    test('rolls over across month and year boundaries', () {
      final s = WaterState(
        glasses: 3,
        streak: 7,
        lastLoggedDate: DateTime(2026, 12, 31),
      );
      final next = s.onOpen(DateTime(2027, 1, 1, 8));
      expect(next.streak, 7);
      expect(next.wilted, isFalse);
    });
  });

  group('logGlass', () {
    test('first ever glass: one glass, streak of one, dated today', () {
      expect(
        const WaterState().logGlass(today),
        WaterState(glasses: 1, streak: 1, lastLoggedDate: todayDate),
      );
    });

    test('later glass the same day: adds one, streak unchanged', () {
      final s = WaterState(glasses: 3, streak: 4, lastLoggedDate: todayDate);
      expect(
        s.logGlass(today),
        WaterState(glasses: 4, streak: 4, lastLoggedDate: todayDate),
      );
    });

    test('first glass after logging yesterday: streak grows', () {
      final s = WaterState(
        glasses: 6,
        streak: 4,
        lastLoggedDate: yesterday,
      ).onOpen(today);
      expect(
        s.logGlass(today),
        WaterState(glasses: 1, streak: 5, lastLoggedDate: todayDate),
      );
    });

    test('at eight and not wilted: does nothing', () {
      final s = WaterState(glasses: 8, streak: 2, lastLoggedDate: todayDate);
      expect(s.canLog, isFalse);
      expect(s.logGlass(today), s);
    });

    test('wilted: clears wilted, one glass, streak of one', () {
      final s = WaterState(
        glasses: 8,
        streak: 9,
        lastLoggedDate: twoDaysAgo,
      ).onOpen(today);
      expect(s.wilted, isTrue);
      expect(s.canLog, isTrue);
      expect(
        s.logGlass(today),
        WaterState(glasses: 1, streak: 1, lastLoggedDate: todayDate),
      );
    });

    test('applies the rollover itself if the day changed while open', () {
      final s = WaterState(glasses: 8, streak: 2, lastLoggedDate: yesterday);
      expect(
        s.logGlass(today),
        WaterState(glasses: 1, streak: 3, lastLoggedDate: todayDate),
      );
    });

    test('eight taps from zero reach the goal with a streak of one', () {
      var s = const WaterState();
      for (var i = 0; i < 8; i++) {
        s = s.logGlass(today);
      }
      expect(s.glasses, 8);
      expect(s.streak, 1);
      expect(s.bloomed, isTrue);
      expect(s.logGlass(today), s);
    });
  });

  group('undoGlass', () {
    test('takes back one glass and keeps the streak', () {
      final s = WaterState(glasses: 4, streak: 3, lastLoggedDate: todayDate);
      expect(
        s.undoGlass(today),
        WaterState(glasses: 3, streak: 3, lastLoggedDate: todayDate),
      );
    });

    test('can step all the way back from eight to zero', () {
      var s = const WaterState();
      for (var i = 0; i < 8; i++) {
        s = s.logGlass(today);
      }
      for (var i = 0; i < 8; i++) {
        expect(s.canUndo(today), isTrue);
        s = s.undoGlass(today);
      }
      expect(s, const WaterState());
      expect(s.canUndo(today), isFalse);
    });

    test('removing the first glass of the day gives the streak day back', () {
      final before = WaterState(
        glasses: 0,
        streak: 4,
        lastLoggedDate: yesterday,
      );
      final logged = before.logGlass(today);
      expect(logged.streak, 5);
      expect(logged.undoGlass(today), before);
      // Logging again counts the day once, not twice.
      expect(logged.undoGlass(today).logGlass(today), logged);
    });

    test('nothing to undo when wilted or on a new day', () {
      const wilted = WaterState(glasses: 0, wilted: true);
      expect(wilted.undoGlass(today), wilted);
      final old = WaterState(glasses: 5, streak: 2, lastLoggedDate: yesterday);
      expect(old.canUndo(today), isFalse);
      expect(old.undoGlass(today), old);
    });
  });

  group('visibleLeaves', () {
    test('one leaf per glass when healthy', () {
      expect(const WaterState(glasses: 5).visibleLeaves, 5);
    });

    test('three leaves when wilted, regardless of count', () {
      expect(const WaterState(glasses: 0, wilted: true).visibleLeaves, 3);
      expect(const WaterState(glasses: 7, wilted: true).visibleLeaves, 3);
    });
  });
}
