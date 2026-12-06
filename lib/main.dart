import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/wink_wheelie_app.dart';

/// Titik masuk utama aplikasi Wink Wheelie (Flutter + Flame + Native MediaPipe).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(const WinkWheelieApp());
}
