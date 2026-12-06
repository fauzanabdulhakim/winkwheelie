import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/game_config.dart';
import '../../domain/repositories/high_score_repository.dart';

/// Penyimpanan lokal skor tertinggi & kalibrasi sensitivitas berbasis SharedPreferences.
class LocalHighScoreRepository implements HighScoreRepository {
  static const String _highScoreKey = 'wink_wheelie_high_score';
  static const String _sensitivityKey = 'wink_wheelie_sensitivity';
  static const String _audioMutedKey = 'wink_wheelie_audio_muted';
  static const String _cameraDisclosureKey =
      'wink_wheelie_camera_disclosure_accepted';

  @override
  Future<int> getHighScore() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_highScoreKey) ?? 0;
  }

  @override
  Future<void> saveHighScore(int score) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final int current = prefs.getInt(_highScoreKey) ?? 0;
    if (score > current) {
      await prefs.setInt(_highScoreKey, score);
    }
  }

  @override
  Future<double> getBlinkSensitivity() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_sensitivityKey) ??
        GameConfig.defaultBlinkSensitivity;
  }

  @override
  Future<void> saveBlinkSensitivity(double sensitivity) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_sensitivityKey, sensitivity.clamp(0.0, 1.0));
  }

  @override
  Future<bool> getAudioMuted() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_audioMutedKey) ?? false;
  }

  @override
  Future<void> saveAudioMuted(bool muted) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_audioMutedKey, muted);
  }

  @override
  Future<bool> getCameraDisclosureAccepted() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_cameraDisclosureKey) ?? false;
  }

  @override
  Future<void> saveCameraDisclosureAccepted(bool accepted) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_cameraDisclosureKey, accepted);
  }
}
