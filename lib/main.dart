import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';
import 'plant_painter.dart';
import 'splash_screen.dart';
import 'storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final storage = await Storage.open();
  runApp(WaterPlantApp(storage: storage));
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
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF378ADD),
          primary: const Color(0xFF378ADD),
          onPrimary: Colors.white,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: Colors.white,
      ),
      // Splash, then onboarding (shown on every launch), then home.
      home: SplashScreen(
        style: PlantStyle.all[storage.plantIndex % PlantStyle.all.length],
        next: (context) => OnboardingScreen(
          onDone: () => Navigator.of(context).pushReplacement(
            fadeThroughRoute(HomeScreen(storage: storage, clock: clock)),
          ),
        ),
      ),
    );
  }
}
