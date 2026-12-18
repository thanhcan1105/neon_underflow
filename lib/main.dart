import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'home_screen.dart';
import 'station_style.dart';

export 'sector_painter.dart' show SectorPainter;
export 'station.dart' show Station;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const UnderflowApp());
}

class UnderflowApp extends StatelessWidget {
  const UnderflowApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Neon Underflow',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: mint,
        onPrimary: background,
        surface: panel,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: background,
      useMaterial3: true,
    ),
    home: const HomeScreen(),
  );
}
