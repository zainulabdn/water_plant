import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import 'water_state.dart';

/// Loads and saves [WaterState] with shared_preferences.
class Storage {
  Storage(this._prefs);

  static const _glassesKey = 'glasses';
  static const _streakKey = 'streak';
  static const _lastLoggedKey = 'lastLoggedDate';
  static const _plantKey = 'plant';
  static const _historyKey = 'history';
  static const _bestStreakKey = 'bestStreak';
  static const _totalKey = 'totalGlasses';

  final SharedPreferences _prefs;

  static Future<Storage> open() async =>
      Storage(await SharedPreferences.getInstance());

  /// Index of the chosen plant variety.
  int get plantIndex => _prefs.getInt(_plantKey) ?? 0;

  Future<void> setPlantIndex(int index) => _prefs.setInt(_plantKey, index);

  /// Calm mode: the user chose to turn the looping and celebratory motion off.
  bool get calmMotion => _prefs.getBool('calmMotion') ?? false;

  Future<void> setCalmMotion(bool calm) => _prefs.setBool('calmMotion', calm);

  /// Whether the sound effects are switched off.
  bool get muted => _prefs.getBool('muted') ?? false;

  Future<void> setMuted(bool muted) => _prefs.setBool('muted', muted);

  /// Index of the chosen theme (see AppLook).
  int get look => _prefs.getInt('look') ?? 0;

  Future<void> setLook(int index) => _prefs.setInt('look', index);

  /// The state as last saved. Call [WaterState.onOpen] on the result.
  /// Each plant keeps its own glasses and streak. Fern (index 0) uses the
  /// original keys.
  static String _suffix(int plant) => plant == 0 ? '' : '_$plant';

  WaterState load(int plant) {
    final x = _suffix(plant);
    final raw = _prefs.getString('$_lastLoggedKey$x');
    final last = raw == null ? null : DateTime.tryParse(raw);
    return WaterState(
      glasses: (_prefs.getInt('$_glassesKey$x') ?? 0).clamp(0, WaterState.goal),
      streak: _prefs.getInt('$_streakKey$x') ?? 0,
      lastLoggedDate: last == null ? null : WaterState.dateOnly(last),
    );
  }

  Future<void> save(WaterState state, int plant) async {
    final x = _suffix(plant);
    await _prefs.setInt('$_glassesKey$x', state.glasses);
    await _prefs.setInt('$_streakKey$x', state.streak);
    final last = state.lastLoggedDate;
    if (last == null) {
      await _prefs.remove('$_lastLoggedKey$x');
    } else {
      final y = last.year.toString().padLeft(4, '0');
      final m = last.month.toString().padLeft(2, '0');
      final d = last.day.toString().padLeft(2, '0');
      await _prefs.setString('$_lastLoggedKey$x', '$y-$m-$d');
    }
  }

  // ---- History and stats (for the stats sheet) ----------------------------

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Glasses logged per day, keyed by yyyy-mm-dd.
  Map<String, int> loadHistory() {
    final raw = _prefs.getString(_historyKey);
    if (raw == null) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  int get bestStreak => _prefs.getInt(_bestStreakKey) ?? 0;

  int get totalGlasses => _prefs.getInt(_totalKey) ?? 0;

  /// Adds [delta] to the day's total across all plants and keeps the stats
  /// in step: +1 for a logged glass, -1 for an undo.
  Future<void> recordDay(WaterState state, DateTime day, int delta) async {
    final history = loadHistory();
    final key = dayKey(day);
    history[key] = math.max(0, (history[key] ?? 0) + delta);
    // Keep roughly the last three months.
    final keys = history.keys.toList()..sort();
    for (final k in keys.take(math.max(0, keys.length - 90))) {
      history.remove(k);
    }
    await _prefs.setString(_historyKey, jsonEncode(history));
    await _prefs.setInt(_totalKey, math.max(0, totalGlasses + delta));
    if (state.streak > bestStreak) {
      await _prefs.setInt(_bestStreakKey, state.streak);
    }
  }

  Future<void> setBestStreak(int value) => _prefs.setInt(_bestStreakKey, value);
}
