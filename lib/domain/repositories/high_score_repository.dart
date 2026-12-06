/// Kontrak penyimpanan skor tertinggi dan preferensi lokal (Clean Architecture).
abstract interface class HighScoreRepository {
  Future<int> getHighScore();
  Future<void> saveHighScore(int score);
  Future<double> getBlinkSensitivity();
  Future<void> saveBlinkSensitivity(double sensitivity);
  Future<bool> getAudioMuted();
  Future<void> saveAudioMuted(bool muted);
  Future<bool> getCameraDisclosureAccepted();
  Future<void> saveCameraDisclosureAccepted(bool accepted);
}
