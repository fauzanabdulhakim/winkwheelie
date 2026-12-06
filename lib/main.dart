import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/wink_wheelie_app.dart';

/// Titik masuk utama aplikasi Wink Wheelie (Flutter + Flame + Native MediaPipe).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Konsistensi penuh tampilan edge-to-edge dari Android 9 hingga Android 16 (API 36)
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const WinkWheelieApp());
}
