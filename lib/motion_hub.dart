import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// The three looks of the home screen.
enum AppLook {
  sky('Sky'),
  neon('Neon'),
  paper('Paper');

  const AppLook(this.label);
  final String label;
}

/// One ripple spreading from where a finger touched the screen.
class TouchRipple {
  TouchRipple(this.at, this.born);
  final Offset at;
  final double born;
}

/// App-wide motion inputs shared by every screen: the phone's tilt, recent
/// touches, the running clock and the compiled shaders.
class MotionHub {
  MotionHub._();

  /// False in widget tests: no sensors, no shaders.
  static bool plugins = true;

  /// Sideways tilt of the phone, -1 to 1, smoothed.
  static final ValueNotifier<double> tilt = ValueNotifier(0);

  /// Where a finger is resting right now, in global coordinates.
  static final ValueNotifier<Offset?> finger = ValueNotifier(null);

  static final List<TouchRipple> ripples = [];
  static final Stopwatch _watch = Stopwatch()..start();

  /// Seconds since the app started.
  static double get now => _watch.elapsedMicroseconds / 1e6;

  static ui.FragmentProgram? water;
  static ui.FragmentProgram? glass;
  static StreamSubscription<AccelerometerEvent>? _accelerometer;

  /// Compiles the shaders. Everything falls back to plain drawing if this
  /// fails, so errors are ignored.
  static Future<void> load() async {
    if (!plugins) return;
    try {
      water = await ui.FragmentProgram.fromAsset('shaders/water.frag');
    } catch (_) {}
    try {
      glass = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    } catch (_) {}
  }

  static void startTilt() {
    if (!plugins || _accelerometer != null) return;
    try {
      _accelerometer =
          accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
              .listen(
                (e) {
                  final target = (-e.x / 9.81).clamp(-1.0, 1.0);
                  final next = tilt.value + (target - tilt.value) * 0.12;
                  if ((next - tilt.value).abs() > 0.002) tilt.value = next;
                },
                onError: (Object _) {},
                cancelOnError: true,
              );
    } catch (_) {
      // No sensor: the water simply stays level.
    }
  }

  static void pause() => _accelerometer?.pause();
  static void resume() => _accelerometer?.resume();

  static void touchDown(Offset at) {
    finger.value = at;
    ripples.add(TouchRipple(at, now));
    if (ripples.length > 4) ripples.removeAt(0);
  }

  static void touchMove(Offset at) => finger.value = at;

  static void touchUp() => finger.value = null;
}

/// Wraps the app so every touch, on any screen, feeds [MotionHub].
class TouchSensor extends StatelessWidget {
  const TouchSensor({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => MotionHub.touchDown(e.position),
      onPointerMove: (e) => MotionHub.touchMove(e.position),
      onPointerUp: (_) => MotionHub.touchUp(),
      onPointerCancel: (_) => MotionHub.touchUp(),
      child: child,
    );
  }
}
