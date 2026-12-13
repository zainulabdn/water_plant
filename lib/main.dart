import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'home_screen.dart';
import 'motion_hub.dart';
import 'onboarding_screen.dart';
import 'plant_painter.dart';
import 'splash_screen.dart';
import 'storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final storage = await Storage.open();
  await MotionHub.load();
  runApp(WaterPlantApp(storage: storage));
}

/// Development shortcut: `--dart-define=START=home` opens the home screen
/// directly. Normal launches always show the splash and onboarding.
const _startAtHome = String.fromEnvironment('START') == 'home';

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
      home: _startAtHome
          ? HomeScreen(storage: storage, clock: clock)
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
