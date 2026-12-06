/// Representasi sampel telemetri wajah dari pipeline kamera native (MediaPipe).
///
/// Nilai [eyeBlinkLeft] dan [eyeBlinkRight] berada pada rentang `0.0` (terbuka penuh)
/// hingga `1.0` (tertutup penuh) sesuai standar 52 blendshapes MediaPipe Face Landmarker.
class BlinkSample {
  const BlinkSample({
    required this.eyeBlinkLeft,
    required this.eyeBlinkRight,
    required this.faceDetected,
    required this.timestampMs,
    this.headYaw = 0.0,
    this.headPitch = 0.0,
    this.inferenceLatencyMs = 0.0,
  });

  final double eyeBlinkLeft;
  final double eyeBlinkRight;
  final bool faceDetected;
  final int timestampMs;
  final double headYaw;
  final double headPitch;
  final double inferenceLatencyMs;

  /// Rata-rata probabilitas penutupan kedua kelopak mata (0.0 - 1.0).
  double get averageBlinkScore =>
      ((eyeBlinkLeft + eyeBlinkRight) / 2.0).clamp(0.0, 1.0);

  /// Nilai maksimum antara mata kiri dan kanan (berguna untuk kedipan cepat).
  double get maxBlinkScore =>
      (eyeBlinkLeft > eyeBlinkRight ? eyeBlinkLeft : eyeBlinkRight)
          .clamp(0.0, 1.0);

  /// Membuat sampel kosong saat wajah tidak terdeteksi di kamera.
  factory BlinkSample.noFace({required int timestampMs}) {
    return BlinkSample(
      eyeBlinkLeft: 0.0,
      eyeBlinkRight: 0.0,
      faceDetected: false,
      timestampMs: timestampMs,
    );
  }
}
