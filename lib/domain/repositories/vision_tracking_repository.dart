import '../entities/blink_sample.dart';

/// Status sesi pelacakan kamera & MediaPipe Face Landmarker.
enum VisionTrackingState {
  idle,
  initializing,
  running,
  permissionDenied,
  unavailable,
  error,
}

/// Informasi sesi kamera native termasuk `textureId` GPU untuk rendering zero-copy.
class VisionSessionInfo {
  const VisionSessionInfo({
    required this.state,
    this.textureId,
    this.previewWidth = 480,
    this.previewHeight = 640,
    this.message,
    this.permanentlyDenied = false,
  });

  final VisionTrackingState state;
  final int? textureId;
  final int previewWidth;
  final int previewHeight;
  final String? message;

  /// Bernilai `true` bila pengguna menolak izin kamera permanen ("Jangan tanya lagi").
  final bool permanentlyDenied;

  bool get hasLivePreview =>
      state == VisionTrackingState.running && textureId != null;
}

/// Kontrak abstrak untuk sumber pelacakan wajah & kedipan mata (Native Bridge).
abstract interface class VisionTrackingRepository {
  /// Memulai kamera depan & MediaPipe Face Landmarker di sisi native.
  Future<VisionSessionInfo> startTracking();

  /// Menghentikan kamera & membebaskan sumber daya GPU/MediaPipe.
  Future<void> stopTracking();

  /// Membuka halaman Pengaturan Aplikasi Android agar pengguna dapat mengaktifkan izin kamera.
  Future<void> openAppSettings();

  /// Aliran data blendshape kedipan real-time dari native ke Dart (< 1 ms overhead).
  Stream<BlinkSample> get blinkSamples;
}
