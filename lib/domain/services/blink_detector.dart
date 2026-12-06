import '../../core/constants/game_config.dart';
import '../entities/blink_sample.dart';

/// Detektor kedipan mata berbasis ambang batas hysteresis + debounce.
///
/// Dirancang khusus untuk menerima nilai blendshape `eyeBlinkLeft` dan
/// `eyeBlinkRight` dari MediaPipe Face Landmarker secara deterministik
/// tanpa false-trigger atau double-trigger.
class BlinkDetector {
  BlinkDetector({
    double sensitivity = GameConfig.defaultBlinkSensitivity,
    this.debounceMs = GameConfig.defaultBlinkDebounceMs,
  }) : _sensitivity = sensitivity.clamp(0.0, 1.0);

  double _sensitivity;
  final int debounceMs;

  bool _eyesClosed = false;
  int _lastBlinkTimestampMs = -100000;

  /// Sensitivitas deteksi (`0.0` = ketat, `1.0` = sangat sensitif).
  double get sensitivity => _sensitivity;

  /// Mengubah sensitivitas secara dinamis saat kalibrasi pengguna.
  void setSensitivity(double value) {
    _sensitivity = value.clamp(0.0, 1.0);
  }

  /// Ambang penutupan mata untuk memicu event kedipan.
  /// Semakin tinggi sensitivitas, semakin rendah ambang tutup yang dibutuhkan.
  double get closeThreshold =>
      GameConfig.maxCloseThreshold -
      (_sensitivity *
          (GameConfig.maxCloseThreshold - GameConfig.minCloseThreshold));

  /// Ambang pembukaan mata agar siklus hysteresis selesai sebelum kedipan berikutnya.
  double get openThreshold =>
      (closeThreshold - GameConfig.hysteresisGap).clamp(0.08, closeThreshold);

  /// Status terkini apakah kelopak mata dianggap sedang menutup.
  bool get isEyesClosed => _eyesClosed;

  /// Memproses satu sampel frame wajah dan mengembalikan `true` tepat satu kali
  /// ketika kedipan baru yang sah terdeteksi.
  bool process(BlinkSample sample) {
    if (!sample.faceDetected) {
      _eyesClosed = false;
      return false;
    }

    final double blinkScore = sample.averageBlinkScore;

    if (!_eyesClosed) {
      if (blinkScore >= closeThreshold) {
        _eyesClosed = true;
        final int elapsedMs = sample.timestampMs - _lastBlinkTimestampMs;
        if (elapsedMs >= debounceMs) {
          _lastBlinkTimestampMs = sample.timestampMs;
          return true;
        }
      }
      return false;
    }

    // Menunggu kelopak mata terbuka di bawah ambang hysteresis sebelum siap mendeteksi lagi
    if (blinkScore <= openThreshold) {
      _eyesClosed = false;
    }
    return false;
  }

  /// Mereset state internal detektor (misalnya saat mulai ulang sesi kamera).
  void reset() {
    _eyesClosed = false;
    _lastBlinkTimestampMs = -100000;
  }
}
