import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'home_screen.dart';
import 'motion_hub.dart';
import 'onboarding_screen.dart';
import 'plant_painter.dart';
import 'splash_screen.dart';
import 'storage.dart';
import 'water_state.dart';

/// Development switches for recording the screenshots and the demo video.
/// In debug builds only, they are read from a `dev.json` file in the app's
/// temporary folder, for example on the simulator:
///
///     echo '{"start":"home","hour":"10"}' > \
///       "$(xcrun simctl get_app_container booted com.example.waterPlant data)/tmp/dev.json"
///
/// * `start: home` skips the splash and onboarding.
/// * `hour: 10` fixes the time of day, so the sky can be chosen.
/// * `look: neon` (or `sky`, `paper`) and `plant: 2` pick a theme and plant.
/// * `demo: 1` empties today's glasses and waters the plant by itself.
Map<String, String> _dev = const {};

Future<void> _readDevSwitches() async {
  if (!kDebugMode) return;
  try {
    final file = File('${Directory.systemTemp.path}/dev.json');
    if (!file.existsSync()) return;
    final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    _dev = json.map((k, v) => MapEntry(k, '$v'));
  } catch (_) {
    // A broken file just means no switches.
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final storage = await Storage.open();
  await _readDevSwitches();
  await _applyDevSwitches(storage);
  await MotionHub.load();
  final hour = int.tryParse(_dev['hour'] ?? '');
  runApp(
    WaterPlantApp(
      storage: storage,
      clock: hour == null
          ? null
          : () {
              final now = DateTime.now();
              return DateTime(
                now.year,
                now.month,
                now.day,
                hour,
                now.minute,
                now.second,
              );
            },
    ),
  );
}

Future<void> _applyDevSwitches(Storage storage) async {
  final look = _dev['look'];
  if (look != null) {
    final index = const ['sky', 'neon', 'paper'].indexOf(look);
    if (index >= 0) await storage.setLook(index);
  }
  final plant = int.tryParse(_dev['plant'] ?? '');
  if (plant != null) await storage.setPlantIndex(plant);
  if (_dev['demo'] == '1') {
    await storage.save(const WaterState(), storage.plantIndex);
  }
}

class WaterPlantApp extends StatelessWidget {
  const WaterPlantApp({super.key, required this.storage, this.clock});

  final Storage storage;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Water Plant',
      debugShowCheckedModeBanner: false,
      // Every touch, on any screen, ripples the water behind it.
      builder: (context, child) => TouchSensor(child: child!),
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Nunito',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF378ADD),
          primary: const Color(0xFF378ADD),
          onPrimary: Colors.white,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
      ),
      // Splash, then onboarding (shown on every launch), then home.
      home: _dev['start'] == 'home'
          ? HomeScreen(
              storage: storage,
              clock: clock,
              demo: _dev['demo'] == '1',
            )
          : SplashScreen(
              style: PlantStyle.all[storage.plantIndex % PlantStyle.all.length],
              next: (context) => OnboardingScreen(
                onDone: () => Navigator.of(context).pushReplacement(
                  waveRoute(HomeScreen(storage: storage, clock: clock)),
                ),
              ),
            ),
    );
  }
}
