import 'package:audioplayers/audioplayers.dart';

/// The app's short sound effects. Every call is safe to make when sound is
/// muted or unavailable; failures are ignored.
class Sfx {
  Sfx({required this.muted});

  /// Set to false to skip the audio plugin entirely (widget tests).
  static bool enabled = true;

  bool muted;
  final Map<String, AudioPlayer> _players = {};
  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) return;
    _configured = true;
    // Mix with whatever the user is already listening to, and stay quiet
    // when the phone's silent switch is on.
    await AudioPlayer.global.setAudioContext(
      AudioContextConfig(respectSilence: true).build(),
    );
  }

  /// Plays `assets/sounds/<name>.wav`.
  Future<void> play(String name, {double volume = 1}) async {
    if (muted || !enabled) return;
    try {
      await _configure();
      final player = _players[name] ??= AudioPlayer();
      await player.stop();
      await player.play(AssetSource('sounds/$name.wav'), volume: volume);
    } catch (_) {
      // Sound is a nicety; never let it break the app.
    }
  }

  void dispose() {
    for (final p in _players.values) {
      p.dispose();
    }
    _players.clear();
  }
}
